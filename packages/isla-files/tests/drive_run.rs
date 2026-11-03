//! `isla-files drive run` against a fake rclone: a scheduled Mirror that
//! would remove more than 50 files removes none of them, a Mirror of an
//! empty folder changes nothing, and a backup removed while it runs
//! leaves no state file.

use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::process::Command;

/// A fake rclone whose "Drive" folder is `$DRIVE`: a dry run reports
/// every file there that the source lacks as a removal, a real sync
/// removes them and logs its arguments to `$DRIVE/../synced`. With
/// `$REMOVE` set, a real sync first removes the backup the way
/// `driveBackupRemove` does (config entry and state file).
const FAKE: &str = r#"#!/bin/sh
dry=no
for arg in "$@"; do [ "$arg" = --dry-run ] && dry=yes; done
if [ $dry = no ] && [ -n "$REMOVE" ]; then
  echo '{"backups":[]}' >"$REMOVE"
  rm -f "$STATE_FILE"
fi
for file in "$DRIVE"/*; do
  [ -e "$file" ] || continue
  name=${file##*/}
  [ -e "$SOURCE/$name" ] && continue
  if [ $dry = yes ]; then
    printf '{"level":"notice","msg":"Skipped delete as --dry-run is set","object":"%s","size":1,"skipped":"delete"}\n' "$name" >&2
  else
    rm "$file"
  fi
done
[ $dry = no ] && echo "$@" >"$DRIVE/../synced"
exit 0
"#;

fn setup(root: &Path, planted: usize) {
    let source = root.join("Docs");
    let drive = root.join("drive");
    std::fs::create_dir_all(&source).unwrap();
    std::fs::create_dir_all(&drive).unwrap();
    std::fs::create_dir_all(root.join("config/isla")).unwrap();
    std::fs::write(source.join("a.txt"), "a").unwrap();
    for i in 0..planted {
        std::fs::write(drive.join(format!("old{i}.txt")), "x").unwrap();
    }
    let fake = root.join("rclone");
    std::fs::write(&fake, FAKE).unwrap();
    std::fs::set_permissions(&fake, std::fs::Permissions::from_mode(0o755)).unwrap();
    let config = serde_json::json!({ "backups": [{
        "id": "aaaa", "source": source, "remote": "gdrive-pessoal", "dest": "Backup/t/Docs",
        "mode": "mirror", "daily": "03:00", "created": 0,
    }]});
    std::fs::write(root.join("config/isla/drive.json"), config.to_string()).unwrap();
}

/// Runs the backup with `args` after `drive run aaaa`; returns its state
/// file, if one is left.
fn run_with(root: &Path, args: &[&str], remove: bool) -> Option<serde_json::Value> {
    let state_file = root.join("state/isla/drive/aaaa.json");
    let mut cmd = Command::new(env!("CARGO_BIN_EXE_isla-files"));
    cmd.args(["drive", "run", "aaaa"])
        .args(args)
        .env("HOME", root)
        .env("XDG_CONFIG_HOME", root.join("config"))
        .env("XDG_STATE_HOME", root.join("state"))
        .env("ISLA_RCLONE", root.join("rclone"))
        .env("DRIVE", root.join("drive"))
        .env("SOURCE", root.join("Docs"))
        .env("STATE_FILE", &state_file);
    if remove {
        cmd.env("REMOVE", root.join("config/isla/drive.json"));
    }
    assert!(cmd.status().unwrap().success());
    std::fs::read(state_file).ok().map(|bytes| serde_json::from_slice(&bytes).unwrap())
}

/// Runs the scheduled backup; returns its state file.
fn run(root: &Path) -> serde_json::Value {
    run_with(root, &[], false).expect("a state file")
}

fn left(root: &Path) -> usize {
    std::fs::read_dir(root.join("drive")).unwrap().count()
}

#[test]
fn too_many_deletes_remove_nothing() {
    let root = tempfile::tempdir().unwrap();
    setup(root.path(), 60);
    let state = run(root.path());
    assert_eq!((state["state"].as_str(), state["reason"].as_str()), (Some("failed"), Some("tooManyDeletes")));
    assert_eq!(state["wouldDelete"], 60);
    assert_eq!(left(root.path()), 60);
    assert!(!root.path().join("synced").exists());
}

#[test]
fn few_deletes_sync_with_the_second_guard() {
    let root = tempfile::tempdir().unwrap();
    setup(root.path(), 3);
    let state = run(root.path());
    assert_eq!(state["state"], "done");
    assert_eq!(left(root.path()), 0);
    let synced = std::fs::read_to_string(root.path().join("synced")).unwrap();
    assert!(synced.starts_with("sync ") && synced.contains("--max-delete 50"), "{synced}");
}

#[test]
fn an_empty_source_changes_nothing() {
    for manual in [false, true] {
        let root = tempfile::tempdir().unwrap();
        setup(root.path(), 3);
        std::fs::remove_file(root.path().join("Docs/a.txt")).unwrap();
        let args: &[&str] = if manual { &["--manual"] } else { &[] };
        let state = run_with(root.path(), args, false).unwrap();
        assert_eq!((state["state"].as_str(), state["reason"].as_str()), (Some("failed"), Some("error")));
        let source = root.path().join("Docs");
        let message = format!("{} is empty or missing, so nothing in Drive was changed", source.display());
        assert_eq!(state["message"].as_str(), Some(message.as_str()));
        assert_eq!(left(root.path()), 3);
        assert!(!root.path().join("synced").exists());
    }
}

#[test]
fn a_backup_removed_while_running_leaves_no_state() {
    let root = tempfile::tempdir().unwrap();
    setup(root.path(), 0);
    assert_eq!(run_with(root.path(), &[], true), None);
    assert!(root.path().join("synced").exists());
}
