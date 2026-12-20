// Tests of the process plumbing through a fake rclone script.

use super::*;

/// A fake rclone: a shell script with `body`, in a temp dir.
fn fake(dir: &tempfile::TempDir, body: &str) -> PathBuf {
    let path = dir.path().join("rclone");
    std::fs::write(&path, format!("#!/bin/sh\n{body}\n")).unwrap();
    std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o755)).unwrap();
    path
}

#[test]
fn runs_short_commands() {
    let dir = tempfile::tempdir().unwrap();
    let ok = fake(&dir, "echo \"$@\"");
    assert_eq!(output_in(ok.as_os_str(), &["listremotes", "--long"]).unwrap(), "listremotes --long\n");
    let bad = fake(
        &dir,
        "echo '2026/11/03 10:00:00 NOTICE: hi' >&2\necho '2026/11/03 10:00:00 ERROR : x: dial tcp: no such host' >&2\nexit 1",
    );
    assert_eq!(output_in(bad.as_os_str(), &["about"]), Err(Failure::Offline));
    let quiet = fake(&dir, "exit 3");
    assert!(matches!(output_in(quiet.as_os_str(), &["x"]), Err(Failure::Error(m)) if m.contains("exited")));
}

#[test]
fn runs_logged_commands_and_stops_them() {
    let dir = tempfile::tempdir().unwrap();
    let lines = dir.path().join("lines");
    std::fs::write(&lines, format!("{STATS}\nnot json\n")).unwrap();
    let ok = fake(&dir, &format!("cat '{}' >&2", lines.display()));
    let mut seen = Vec::new();
    let ended = run_logged_in(ok.as_os_str(), &["copy"], &mut |line| seen.push(line.clone()), &|| false);
    assert_eq!(ended, Ended::Done);
    assert_eq!(seen.len(), 2);
    assert!(seen[0].stats.is_some());
    let failing = fake(
        &dir,
        r#"echo '{"level":"error","msg":"Failed to copy: --max-delete threshold reached"}' >&2; exit 7"#,
    );
    let ended = run_logged_in(failing.as_os_str(), &["sync"], &mut |_| {}, &|| false);
    assert_eq!(ended, Ended::Failed(Failure::TooManyDeletes));
    let slow = fake(&dir, "trap 'exit 143' TERM\nwhile :; do sleep 0.05; done");
    let ended = run_logged_in(slow.as_os_str(), &["copy"], &mut |_| {}, &|| true);
    assert_eq!(ended, Ended::Stopped);
}

#[test]
fn a_stop_as_rclone_dies_is_a_stop() {
    // The whole process group got SIGTERM: rclone is gone before the
    // run's own loop sees the stop.
    let dir = tempfile::tempdir().unwrap();
    let gone = dir.path().join("gone");
    let dying = fake(&dir, &format!("touch '{}'\nexit 143", gone.display()));
    let ended = run_logged_in(dying.as_os_str(), &["sync"], &mut |_| {}, &|| gone.exists());
    assert_eq!(ended, Ended::Stopped);
}
