//! Tests of packed runs with the real restic on a local repository: the
//! first run makes it, a second adds only what changed, the dry run's
//! counts, the empty folder refused, the end states, the prune's
//! bookkeeping and stale locks removed (live ones kept); with a fake
//! restic, a backup tried again after `unlock`.

use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::process::{Child, Stdio};
use std::time::{Duration, Instant};

use chrono::{FixedOffset, TimeZone};

use super::super::super::config::{Backup, Mode};
use super::super::super::rclone::{Ended, Failure};
use super::super::super::restic::{self, Restic, WRONG_PASSWORD};
use super::super::run::{end, guard};
use super::super::schedule::is_due;
use super::super::state::Status;
use super::{PRUNE_EVERY, plan, prune_failed, prune_if_due, transfer};

const HOST: &str = "desk";

/// A folder of 30 small files and one in a subfolder, its backup and a
/// local repository beside it.
fn setup(dir: &Path) -> (Restic, Backup) {
    let source = dir.join("Videos");
    std::fs::create_dir_all(source.join("frames")).unwrap();
    for i in 0..30 {
        std::fs::write(source.join("frames").join(format!("{i:04}.png")), format!("frame {i}").repeat(40))
            .unwrap();
    }
    std::fs::write(source.join("cut.txt"), "the cut").unwrap();
    let backup = Backup {
        id: "k3f9".into(),
        source: source.to_string_lossy().into_owned(),
        remote: "gdrive-pessoal".into(),
        dest: "Backup/Packed".into(),
        mode: Mode::Packed,
        daily: String::new(),
        created: 0,
    };
    (restic::local(dir), backup)
}

fn run(restic: &Restic, backup: &Backup) -> Status {
    let mut status = Status { state: "running".into(), ..Status::default() };
    let ended = transfer(restic, backup, HOST, &mut status, &mut |_| {}, &|| false);
    assert_eq!(ended, Ended::Done);
    end(&mut status, ended, backup);
    status
}

#[test]
fn backs_up_then_adds_only_what_changed() {
    let dir = tempfile::tempdir().unwrap();
    let (restic, backup) = setup(dir.path());
    // No repository yet: the plan is every file, and nothing is made.
    let first = plan(&restic, &backup, HOST).unwrap();
    assert_eq!((first.copy, first.delete, first.unchanged), (31, 0, 0));
    assert_eq!(first.copy_bytes, crate::fs::jobs::measure(Path::new(&backup.source)).0);
    assert!(!restic.exists().unwrap());
    let done = run(&restic, &backup);
    assert_eq!((done.state.as_str(), done.result.copied, done.result.deleted), ("done", 31, 0));
    assert!(done.result.bytes > 0 && done.last_success > 0);
    let tagged = restic.output(&["snapshots", "--json", "--tag", "isla-k3f9", "--host", HOST]).unwrap();
    assert_eq!(serde_json::from_str::<Vec<serde_json::Value>>(&tagged).unwrap().len(), 1);
    // One file changed, one new: the plan and the second run see two.
    std::fs::write(Path::new(&backup.source).join("cut.txt"), "the final cut").unwrap();
    std::fs::write(Path::new(&backup.source).join("frames/0030.png"), "frame 30").unwrap();
    let second = plan(&restic, &backup, HOST).unwrap();
    assert_eq!((second.copy, second.unchanged, second.delete), (2, 30, 0));
    assert!(second.copy_bytes > 0 && second.deletes.is_empty());
    let again = run(&restic, &backup);
    assert_eq!((again.state.as_str(), again.result.copied), ("done", 2));
}

#[test]
fn refuses_an_empty_folder_and_a_wrong_password() {
    let dir = tempfile::tempdir().unwrap();
    let (restic, mut backup) = setup(dir.path());
    let refused = |backup: &Backup| {
        let ended = guard(backup, false, &mut Status::default(), |_| panic!("no dry run for packed"));
        matches!(ended, Some(Ended::Failed(Failure::Error(m))) if m.ends_with("is empty or missing, so nothing in Drive was changed"))
    };
    assert!(guard(&backup, false, &mut Status::default(), |_| panic!("no dry run")).is_none());
    let empty = dir.path().join("empty");
    std::fs::create_dir(&empty).unwrap();
    backup.source = empty.to_string_lossy().into_owned();
    assert!(refused(&backup));
    backup.source = dir.path().join("gone").to_string_lossy().into_owned();
    assert!(refused(&backup));
    let (_, backup) = setup(dir.path());
    restic.ensure().unwrap();
    std::fs::write(dir.path().join("wrong"), "not it").unwrap();
    let wrong = Restic { password_file: dir.path().join("wrong"), ..restic };
    let mut status = Status::default();
    let ended = transfer(&wrong, &backup, HOST, &mut status, &mut |_| {}, &|| false);
    end(&mut status, ended, &backup);
    assert_eq!((status.state.as_str(), status.reason.as_str()), ("failed", "error"));
    assert_eq!(status.message, WRONG_PASSWORD);
}

#[test]
fn stops_and_waits_for_a_locked_repository() {
    let dir = tempfile::tempdir().unwrap();
    let (restic, backup) = setup(dir.path());
    let mut status = Status::default();
    let ended = transfer(&restic, &backup, HOST, &mut status, &mut |_| {}, &|| true);
    assert_eq!(ended, Ended::Stopped);
    end(&mut status, ended, &backup);
    assert_eq!((status.state.as_str(), status.reason.as_str()), ("idle", "stopped"));
    let mut locked = Status { started: 100, ..Status::default() };
    end(&mut locked, Ended::Failed(Failure::Locked), &backup);
    assert_eq!((locked.state.as_str(), locked.reason.as_str(), locked.retry_at), ("waiting", "locked", 0));
    let now = FixedOffset::west_opt(3 * 3600).unwrap().with_ymd_and_hms(2026, 11, 3, 10, 0, 0).unwrap();
    assert!(is_due(&backup, &locked, &now));
}

#[test]
fn prunes_once_a_week() {
    let dir = tempfile::tempdir().unwrap();
    let (restic, backup) = setup(dir.path());
    let mut status = run(&restic, &backup);
    let now = 1_800_000_000;
    prune_if_due(&restic, &backup, HOST, &mut status, now, &|| false);
    assert_eq!(status.last_prune, now);
    // Within the week nothing runs; past it, it runs again.
    prune_if_due(&restic, &backup, HOST, &mut status, now + PRUNE_EVERY, &|| false);
    assert_eq!(status.last_prune, now);
    prune_if_due(&restic, &backup, HOST, &mut status, now + PRUNE_EVERY + 1, &|| false);
    assert_eq!(status.last_prune, now + PRUNE_EVERY + 1);
    let kept = restic.output(&["snapshots", "--json", "--tag", "isla-k3f9"]).unwrap();
    assert_eq!(serde_json::from_str::<Vec<serde_json::Value>>(&kept).unwrap().len(), 1);
    // A failed prune leaves `lastPrune` for the next run to try again.
    std::fs::write(dir.path().join("wrong"), "not it").unwrap();
    let wrong = Restic { password_file: dir.path().join("wrong"), ..restic };
    prune_if_due(&wrong, &backup, HOST, &mut status, now + 3 * PRUNE_EVERY, &|| false);
    assert_eq!(status.last_prune, now + PRUNE_EVERY + 1);
    assert_eq!(status.message, prune_failed(&Failure::Error(WRONG_PASSWORD.into())));
    assert_eq!(status.state, "done");
}

fn locks(dir: &Path) -> usize {
    std::fs::read_dir(dir.join("repo/locks")).map_or(0, |locks| locks.count())
}

/// A `restic backup --stdin` that holds a lock on the repository while it
/// waits for its input.
fn holding(restic: &Restic, dir: &Path) -> Child {
    let args = ["backup", "--stdin", "--stdin-filename", "held", "--host", HOST];
    let child = restic
        .command(&args)
        .stdin(Stdio::piped())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
        .unwrap();
    let deadline = Instant::now() + Duration::from_secs(30);
    while locks(dir) == 0 && Instant::now() < deadline {
        std::thread::sleep(Duration::from_millis(50));
    }
    assert_eq!(locks(dir), 1);
    child
}

#[test]
fn removes_a_stale_lock_but_never_a_live_one() {
    let dir = tempfile::tempdir().unwrap();
    let (restic, backup) = setup(dir.path());
    let mut status = run(&restic, &backup);
    let now = 1_800_000_000;
    // A live restic holds the repository: its lock stays, the prune waits.
    let mut live = holding(&restic, dir.path());
    prune_if_due(&restic, &backup, HOST, &mut status, now, &|| false);
    assert_eq!((status.last_prune, status.message.as_str()), (0, prune_failed(&Failure::Locked).as_str()));
    assert_eq!(locks(dir.path()), 1);
    // Killed, it leaves its lock behind: the next prune removes it.
    live.kill().unwrap();
    live.wait().unwrap();
    assert_eq!(locks(dir.path()), 1);
    status.message.clear();
    prune_if_due(&restic, &backup, HOST, &mut status, now, &|| false);
    assert_eq!((status.last_prune, status.message.as_str()), (now, ""));
    assert_eq!(locks(dir.path()), 0);
}

/// A restic whose repository exists and whose backup finds it locked
/// until `unlock` ran, logging each command line.
const LOCKED_UNTIL_UNLOCK: &str = r#"#!/bin/sh
echo "$*" >> "$0.log"
case "$*" in
  *cat\ config*) exit 0 ;;
  unlock*) touch "$0.unlocked"; exit 0 ;;
esac
if [ -e "$0.unlocked" ]; then
  echo '{"message_type":"summary","files_new":2,"files_changed":1,"files_unmodified":0,"data_added":30}'
  exit 0
fi
echo '{"message_type":"exit_error","code":11,"message":"unable to create lock in backend: repository is already locked by PID 7 on desk by u"}' >&2
exit 11
"#;

#[test]
fn backs_up_again_after_unlocking() {
    let dir = tempfile::tempdir().unwrap();
    let (restic, backup) = setup(dir.path());
    let bin = dir.path().join("restic");
    std::fs::write(&bin, LOCKED_UNTIL_UNLOCK).unwrap();
    std::fs::set_permissions(&bin, std::fs::Permissions::from_mode(0o755)).unwrap();
    let fake = Restic { bin: bin.clone().into(), ..restic };
    let status = run(&fake, &backup);
    assert_eq!((status.state.as_str(), status.result.copied, status.result.bytes), ("done", 3, 30));
    let log = std::fs::read_to_string(dir.path().join("restic.log")).unwrap();
    let verbs: Vec<&str> = log.lines().map(|line| line.split(' ').next().unwrap_or_default()).collect();
    assert_eq!(verbs, ["cat", "backup", "unlock", "backup"]);
    assert!(log.lines().any(|line| line == "unlock"), "{log}");
}
