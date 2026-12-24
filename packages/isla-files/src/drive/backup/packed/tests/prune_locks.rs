// Tests of the weekly prune, stale locks and unlocking.

use super::*;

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

/// The locks restic sees. It writes one as `<id>-tmp-<n>` and then renames
/// it: until then the repository is not locked yet.
fn locks(dir: &Path) -> usize {
    let finished = |name: std::ffi::OsString| !name.to_string_lossy().contains("-tmp-");
    std::fs::read_dir(dir.join("repo/locks"))
        .map_or(0, |locks| locks.flatten().filter(|lock| finished(lock.file_name())).count())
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
