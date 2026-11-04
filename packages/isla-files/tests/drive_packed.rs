//! Packed backups end to end with the real restic on local repositories
//! (`ISLA_RESTIC_LOCAL`): `drive run` makes the repository, backs up and
//! prunes, then adds only what changed; a locked repository waits; the
//! core offers Packed only with a password, mounts through the sandbox's
//! stand-in and refuses thumbnails there.

use std::io::{BufRead, BufReader, Write};
use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};

use serde_json::{Value, json};

/// An rclone with one account, enough for the core's account checks.
const RCLONE: &str =
    "#!/bin/sh\ncase \"$1\" in listremotes) echo 'gdrive-pessoal: drive' ;; *) exit 1 ;; esac\n";
/// A restic whose repository exists and is always locked.
const LOCKED: &str = r#"#!/bin/sh
case "$*" in *cat\ config*) exit 0 ;; esac
echo '{"message_type":"exit_error","code":11,"message":"unable to create lock in backend: repository is already locked by PID 7 on desk by u"}' >&2
exit 11
"#;

fn script(path: &Path, text: &str) {
    std::fs::write(path, text).unwrap();
    std::fs::set_permissions(path, std::fs::Permissions::from_mode(0o755)).unwrap();
}

/// A folder of two files, its packed backup `aaaa`, the fake rclone and a
/// password.
fn setup(root: &Path) {
    let source = root.join("Videos");
    std::fs::create_dir_all(&source).unwrap();
    std::fs::create_dir_all(root.join("config/isla")).unwrap();
    std::fs::write(source.join("a.txt"), "a").unwrap();
    std::fs::write(source.join("b.txt"), "b").unwrap();
    script(&root.join("rclone"), RCLONE);
    std::fs::write(root.join("password"), "test password").unwrap();
    let config = json!({ "backups": [{
        "id": "aaaa", "source": source, "remote": "gdrive-pessoal", "dest": "Backup/Packed",
        "mode": "packed", "daily": "03:00", "created": 0,
    }]});
    std::fs::write(root.join("config/isla/drive.json"), config.to_string()).unwrap();
}

fn env(cmd: &mut Command, root: &Path) {
    cmd.env("HOME", root)
        .env("XDG_CONFIG_HOME", root.join("config"))
        .env("XDG_STATE_HOME", root.join("state"))
        .env("XDG_DATA_HOME", root.join("data"))
        .env("XDG_CACHE_HOME", root.join("cache"))
        .env("XDG_RUNTIME_DIR", root.join("run"))
        .env("DBUS_SESSION_BUS_ADDRESS", "unix:path=/nonexistent")
        .env("ISLA_RCLONE", root.join("rclone"))
        .env("ISLA_RESTIC_LOCAL", root.join("restic"))
        .env("ISLA_RESTIC_PASSWORD_FILE", root.join("password"))
        .env("ISLA_RESTIC_MOUNT_FAKE", "1");
}

/// `drive run aaaa --manual`; its state file.
fn run(root: &Path, restic: Option<&Path>) -> Value {
    let mut cmd = Command::new(env!("CARGO_BIN_EXE_isla-files"));
    cmd.args(["drive", "run", "aaaa", "--manual"]);
    env(&mut cmd, root);
    if let Some(restic) = restic {
        cmd.env("ISLA_RESTIC", restic);
    }
    assert!(cmd.status().unwrap().success());
    serde_json::from_slice(&std::fs::read(root.join("state/isla/drive/aaaa.json")).unwrap()).unwrap()
}

#[test]
fn runs_prunes_and_adds_only_changes() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    setup(root);
    let first = run(root, None);
    assert_eq!((&first["state"], &first["reason"]), (&json!("done"), &json!("")));
    assert_eq!((&first["result"]["copied"], &first["result"]["deleted"]), (&json!(2), &json!(0)));
    assert!(root.join("restic/gdrive-pessoal/config").is_file());
    let pruned = first["lastPrune"].as_i64().unwrap();
    assert!(pruned >= first["started"].as_i64().unwrap());
    std::fs::write(root.join("Videos/c.txt"), "c").unwrap();
    let second = run(root, None);
    assert_eq!((&second["state"], &second["result"]["copied"]), (&json!("done"), &json!(1)));
    assert_eq!(second["lastPrune"], pruned);
    // Another restic holds the repository: the run waits and `due` retries.
    script(&root.join("locked"), LOCKED);
    let locked = run(root, Some(&root.join("locked")));
    assert_eq!((&locked["state"], &locked["reason"]), (&json!("waiting"), &json!("locked")));
    assert_eq!(
        (locked["lastPrune"].as_i64(), locked["lastSuccess"].as_i64()),
        (Some(pruned), second["lastSuccess"].as_i64())
    );
}

struct Core {
    child: Child,
    stdin: ChildStdin,
    stdout: BufReader<ChildStdout>,
    next: u64,
}

impl Core {
    fn start(root: &Path, password: &str) -> Core {
        let mut cmd = Command::new(env!("CARGO_BIN_EXE_isla-files"));
        env(&mut cmd, root);
        cmd.env("ISLA_RESTIC_PASSWORD_FILE", root.join(password));
        let mut child =
            cmd.stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn().unwrap();
        let stdin = child.stdin.take().unwrap();
        let stdout = BufReader::new(child.stdout.take().unwrap());
        Core { child, stdin, stdout, next: 1 }
    }

    /// The reply to `cmd` (events and other lines are skipped).
    fn ask(&mut self, cmd: &str, mut req: Value) -> Value {
        let id = self.next;
        self.next += 1;
        req["id"] = id.into();
        req["cmd"] = cmd.into();
        writeln!(self.stdin, "{req}").unwrap();
        let mut line = String::new();
        loop {
            line.clear();
            assert!(self.stdout.read_line(&mut line).unwrap() > 0, "the core ended");
            let reply: Value = serde_json::from_str(&line).unwrap();
            if reply["id"] == id {
                return reply;
            }
        }
    }
}

impl Drop for Core {
    fn drop(&mut self) {
        let _ = self.child.kill();
        let _ = self.child.wait();
    }
}

#[test]
fn offers_mounts_and_guards_packed_backups() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    setup(root);
    std::fs::write(root.join("empty"), "").unwrap();
    for missing in ["empty", "nowhere"] {
        let mut core = Core::start(root, missing);
        assert_eq!(core.ask("driveBackups", json!({}))["result"]["packed"], false);
        let draft = json!({ "source": root.join("Videos"), "remote": "gdrive-pessoal", "mode": "packed" });
        let refused = core.ask("driveBackupSave", json!({ "backup": draft }));
        assert_eq!(refused["error"], "Packed backups need a repository password");
    }
    run(root, None);
    let mut core = Core::start(root, "password");
    assert_eq!(core.ask("driveBackups", json!({}))["result"]["packed"], true);
    // Nothing changed: no file to add (restic may still store a new tree).
    let mut plan = core.ask("driveBackupPlan", json!({ "backup": "aaaa" }))["result"].clone();
    assert!(plan["copyBytes"].as_u64().is_some());
    plan["copyBytes"] = 0.into();
    assert_eq!(
        plan,
        json!({ "copy": 0, "copyBytes": 0, "delete": 0, "unchanged": 2, "deletes": [], "dest": "Backup/Packed" })
    );
    let mounted = core.ask("drivePackedMount", json!({ "remote": "gdrive-pessoal" }));
    let path = root.join("run/isla/packed/gdrive-pessoal");
    assert_eq!(mounted["result"]["path"], path.to_string_lossy().as_ref());
    let latest =
        path.join("tags/isla-aaaa/latest").join(root.join("Videos/a.txt").strip_prefix("/").unwrap());
    assert_eq!(std::fs::read_to_string(&latest).unwrap(), "a");
    let thumbs = core.ask("thumbs", json!({ "paths": [latest] }));
    assert!(thumbs["error"].as_str().unwrap().starts_with("not available in a packed backup"));
    assert!(core.ask("drivePackedMount", json!({ "remote": "photos" }))["error"].is_string());
}
