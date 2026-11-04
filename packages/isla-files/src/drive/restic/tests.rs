//! Tests of restic's runner: its command line and environment, the JSON
//! lines restic 0.19 writes (captured from real runs), why a command
//! failed, and a local repository made on first use, once when two runs
//! race.

use std::ffi::OsStr;

use super::super::rclone::Failure;
use super::json::{self, Out, Summary};
use super::{RCLONE_ARGS, Restic, Said, WRONG_PASSWORD};

const STATUS: &str = r#"{"message_type":"status","percent_done":0.5620791527777778,"total_files":6,"files_done":2,"total_bytes":360000000,"bytes_done":202348495,"current_files":["/tmp/rtest/big2/c3","/tmp/rtest/big2/c4"]}"#;
const SUMMARY: &str = r#"{"message_type":"summary","files_new":1,"files_changed":0,"files_unmodified":21,"dirs_new":0,"dirs_changed":3,"dirs_unmodified":1,"data_blobs":1,"tree_blobs":4,"data_added":8987,"data_added_packed":2414,"total_files_processed":22,"total_bytes_processed":60005,"total_duration":0.488865801,"backup_start":"2026-11-03T22:27:32.182497459-03:00","backup_end":"2026-11-03T22:27:32.671363285-03:00","snapshot_id":"4dcd79cc10a86c76c4d145855cadd63bc8af52f9b6fab7849c57807b9f9ffc71","dry_run":true}"#;
const ITEM_ERROR: &str = r#"{"message_type":"error","error":{"message":"open /tmp/rtest/src/secret: permission denied"},"during":"archival","item":"/tmp/rtest/src/secret"}"#;
const PARTIAL: &str = r#"{"message_type":"exit_error","code":3,"message":"Warning: at least one source file could not be read"}"#;
const WRONG: &str =
    r#"{"message_type":"exit_error","code":12,"message":"Fatal: wrong password or no key found"}"#;
const MISSING: &str = r#"{"message_type":"exit_error","code":10,"message":"Fatal: repository does not exist: unable to open config file: stat /tmp/rtest/none/config: no such file or directory\nIs there a repository at the following location?\n/tmp/rtest/none"}"#;
const LOCKED: &str = r#"{"message_type":"exit_error","code":11,"message":"unable to create lock in backend: repository is already locked by PID 2963636 on desktop by user (UID 1000, GID 100)\nlock was created at 2026-11-03 22:28:07 (3.003480332s ago)\nstorage ID c0f0f548\nthe `unlock` command can be used to remove stale locks"}"#;

fn said(lines: &[&str]) -> Said {
    let mut said = Said::default();
    lines.iter().for_each(|line| said.note(line));
    said
}

#[test]
fn reads_status_and_summary_lines() {
    let Out::Status(status) = Out::parse(STATUS) else { panic!("not a status line") };
    let stats = json::stats(&status, "/tmp/rtest/big2", 2.0);
    assert_eq!(
        (stats.bytes, stats.total_bytes, stats.files, stats.total_files, stats.eta),
        (202_348_495, 360_000_000, 2, 6, 0)
    );
    assert_eq!(stats.speed, 101_174_248);
    let names: Vec<_> = stats.transferring.iter().map(|t| (t.name.as_str(), t.size, t.bytes)).collect();
    assert_eq!(names, [("c3", 0, 0), ("c4", 0, 0)]);
    let timed =
        STATUS.replace("\"total_files\"", "\"seconds_elapsed\":4,\"seconds_remaining\":3,\"total_files\"");
    let Out::Status(status) = Out::parse(&timed) else { panic!("not a status line") };
    let stats = json::stats(&status, "/elsewhere", 0.0);
    assert_eq!((stats.speed, stats.eta), (50_587_124, 3));
    assert_eq!(stats.transferring[0].name, "/tmp/rtest/big2/c3");
    let summary = Summary { files_new: 1, files_changed: 0, files_unmodified: 21, data_added: 8987 };
    assert_eq!(Out::parse(SUMMARY), Out::Summary(summary));
    assert_eq!(Out::parse("Loading snapshots..."), Out::Other);
    assert_eq!(Out::parse(r#"{"message_type":"verbose_status"}"#), Out::Other);
}

#[test]
fn classifies_failures() {
    assert_eq!(said(&[WRONG]).failure(Some(12), "x"), Failure::Error(WRONG_PASSWORD.into()));
    assert_eq!(
        said(&["Fatal: wrong password or no key found"]).failure(Some(1), "x"),
        Failure::Error(WRONG_PASSWORD.into())
    );
    assert_eq!(said(&[LOCKED]).failure(Some(11), "x"), Failure::Locked);
    assert_eq!(said(&[LOCKED]).failure(Some(1), "x"), Failure::Locked);
    let missing = said(&[MISSING]);
    assert!(missing.missing_repository(Some(10)) && !said(&[WRONG]).missing_repository(Some(12)));
    assert!(
        matches!(missing.failure(Some(10), "x"), Failure::Error(m) if m.starts_with("repository does not exist"))
    );
    // A backup that could not read a file names the file.
    let partial = said(&[ITEM_ERROR, PARTIAL]).failure(Some(3), "x");
    assert_eq!(partial, Failure::Error("open /tmp/rtest/src/secret: permission denied".into()));
    // What rclone (restic's backend) says classifies as for rclone.
    let token = "2026/11/03 22:00:00 ERROR : : couldn't fetch token: invalid_grant: maybe token expired?";
    let fatal = r#"{"message_type":"exit_error","code":1,"message":"Fatal: unable to open repository at rclone:gdrive-pessoal:Backup/Packed: error talking HTTP to rclone: exit status 1"}"#;
    assert_eq!(said(&[token, fatal]).failure(Some(1), "x"), Failure::SignedOut);
    let offline =
        "2026/11/03 22:00:00 ERROR : Backup/Packed: dial tcp: lookup www.googleapis.com: no such host";
    assert_eq!(said(&[offline, fatal]).failure(Some(1), "x"), Failure::Offline);
    let plain = said(&[fatal]).failure(Some(1), "x");
    assert!(matches!(plain, Failure::Error(m) if m.starts_with("unable to open repository at rclone:")));
    assert_eq!(said(&[]).failure(Some(1), "restic exited"), Failure::Error("restic exited".into()));
}

#[test]
fn passes_repository_password_and_rclone() {
    let restic = Restic {
        bin: "restic".into(),
        repository: "rclone:gdrive-pessoal:Backup/Packed".into(),
        password_file: "/run/secrets/restic".into(),
        rclone: Some("/nix/store/x-rclone/bin/rclone".into()),
        cache: None,
        init_lock: "/tmp/init.lock".into(),
    };
    let cmd = restic.command(&["snapshots", "--json"]);
    let args: Vec<&OsStr> = cmd.get_args().collect();
    let program = OsStr::new("rclone.program=/nix/store/x-rclone/bin/rclone");
    assert_eq!(
        args,
        [
            "-o".as_ref(),
            program,
            "-o".as_ref(),
            RCLONE_ARGS.as_ref(),
            "snapshots".as_ref(),
            "--json".as_ref()
        ]
    );
    assert_eq!(RCLONE_ARGS, "rclone.args=serve restic --stdio --drive-stop-on-upload-limit");
    let env = |key: &str| {
        cmd.get_envs().find(|(k, _)| *k == key).map(|(_, v)| v.map(|v| v.to_string_lossy().into_owned()))
    };
    assert_eq!(env("RESTIC_REPOSITORY"), Some(Some("rclone:gdrive-pessoal:Backup/Packed".into())));
    assert_eq!(env("RESTIC_PASSWORD_FILE"), Some(Some("/run/secrets/restic".into())));
    assert_eq!(env("RESTIC_PASSWORD"), Some(None));
    assert_eq!(env("RESTIC_CACHE_DIR"), None);
    assert!(env("PATH").flatten().is_some_and(|path| path.starts_with("/run/wrappers/bin")));
    // A local repository runs no rclone.
    let local = Restic { rclone: None, ..restic };
    assert_eq!(local.command(&["init"]).get_args().collect::<Vec<_>>(), ["init"]);
}

#[test]
fn makes_the_repository_once() {
    let dir = tempfile::tempdir().unwrap();
    let restic = super::local(dir.path());
    assert!(!restic.exists().unwrap());
    // Two first runs at once: one makes it, the other finds it made.
    let racing: Vec<_> = (0..2)
        .map(|_| {
            let restic = restic.clone();
            std::thread::spawn(move || restic.ensure())
        })
        .collect();
    for run in racing {
        assert_eq!(run.join().unwrap(), Ok(()));
    }
    assert!(restic.exists().unwrap() && dir.path().join("repo/config").is_file());
    assert_eq!(std::fs::read_dir(dir.path().join("repo/keys")).unwrap().count(), 1);
    restic.ensure().unwrap();
    std::fs::write(dir.path().join("wrong"), "not it").unwrap();
    let wrong = Restic { password_file: dir.path().join("wrong"), ..restic };
    assert_eq!(wrong.exists(), Err(Failure::Error(WRONG_PASSWORD.into())));
    assert_eq!(wrong.ensure(), Err(Failure::Error(WRONG_PASSWORD.into())));
}
