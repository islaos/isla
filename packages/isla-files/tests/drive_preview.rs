//! Quick Look on Drive files through the core and the sandbox's fake
//! rclone (tools/drive/fake_rclone.py): `driveUrl` serves byte ranges from
//! one server per account, `readText` cats a file's start, `driveFetch`
//! copies a small file and refuses a big one or a folder; the fake stops a
//! copy past `--max-transfer` as rclone does.

use std::io::{BufRead, BufReader, Read, Write};
use std::net::TcpStream;
use std::path::{Path, PathBuf};
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};

use serde_json::{Value, json};

/// The fake beside the crate; the Nix build's source copy lacks it.
fn fake() -> Option<PathBuf> {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../tools/drive/fake_rclone.py");
    path.exists().then_some(path)
}

struct Core {
    child: Child,
    stdin: ChildStdin,
    stdout: BufReader<ChildStdout>,
    next: u64,
}

impl Core {
    fn start(root: &Path, fake: &Path) -> Core {
        let mut child = Command::new(env!("CARGO_BIN_EXE_isla-files"))
            .env("HOME", root)
            .env("XDG_CONFIG_HOME", root.join("config"))
            .env("XDG_STATE_HOME", root.join("state"))
            .env("XDG_DATA_HOME", root.join("data"))
            .env("XDG_CACHE_HOME", root.join("cache"))
            .env("XDG_RUNTIME_DIR", root.join("run"))
            .env("DBUS_SESSION_BUS_ADDRESS", "unix:path=/nonexistent")
            .env("ISLA_RCLONE", fake)
            .env("ISLA_FAKE_DRIVE", root.join("drive"))
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::null())
            .spawn()
            .unwrap();
        let stdin = child.stdin.take().unwrap();
        let stdout = BufReader::new(child.stdout.take().unwrap());
        Core { child, stdin, stdout, next: 1 }
    }

    /// The reply to `cmd` (events and other lines are skipped).
    fn ask(&mut self, cmd: &str, args: Value) -> Value {
        let id = self.next;
        self.next += 1;
        let mut req = args;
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

/// GET `url` with a `Range` header; the status line, headers and body.
fn get(url: &str, range: &str) -> (String, Vec<u8>) {
    let rest = url.strip_prefix("http://").unwrap();
    let (host, path) = rest.split_once('/').unwrap();
    let mut stream = TcpStream::connect(host).unwrap();
    write!(stream, "GET /{path} HTTP/1.1\r\nHost: {host}\r\nRange: {range}\r\nConnection: close\r\n\r\n")
        .unwrap();
    let mut answer = Vec::new();
    stream.read_to_end(&mut answer).unwrap();
    let end = answer.windows(4).position(|w| w == b"\r\n\r\n").unwrap();
    (String::from_utf8_lossy(&answer[..end]).into_owned(), answer[end + 4..].to_vec())
}

/// A core on a freshly seeded fake in `root`, or None without the fake.
fn start(root: &Path) -> Option<Core> {
    let Some(fake) = fake() else {
        eprintln!("skipped: tools/drive/fake_rclone.py is not beside this crate");
        return None;
    };
    // Seeded before the core's start asks every account at once.
    ctl(root, &["status"]);
    Some(Core::start(root, &fake))
}

/// The fake's calls so far.
fn calls(root: &Path) -> String {
    std::fs::read_to_string(root.join("drive/calls.log")).unwrap()
}

#[test]
fn drive_urls_stream_byte_ranges() {
    let root = tempfile::tempdir().unwrap();
    let Some(mut core) = start(root.path()) else { return };
    let movie = "drive:gdrive-pessoal/Movies/Aftersun (2022).mkv";
    let reply = core.ask("driveUrl", json!({ "path": movie }));
    let url = reply["result"]["url"].as_str().unwrap_or_else(|| panic!("{reply}")).to_owned();
    let base = url.strip_suffix("Movies/Aftersun%20%282022%29.mkv").unwrap();
    let token = base.trim_end_matches('/').rsplit('/').next().unwrap();
    assert_eq!(token.len(), 32, "{url}");
    let (head, body) = get(&url, "bytes=100-199");
    assert!(head.starts_with("HTTP/1.1 206"), "{head}");
    assert!(head.contains("Content-Range: bytes 100-199/2254438400"), "{head}");
    assert_eq!(body, vec![0; 100]);
    // Without the token there is nothing.
    let (head, _) = get(&url.replace(&format!("/{token}/"), "/"), "bytes=0-9");
    assert!(head.starts_with("HTTP/1.1 404"), "{head}");
    // The same account's server serves the next file; no rclone call but
    // the one server.
    let todo = core.ask("driveUrl", json!({ "path": "drive:gdrive-pessoal/notes/todo.md" }));
    assert!(todo["result"]["url"].as_str().unwrap().starts_with(base));
    let log = calls(root.path());
    assert_eq!(log.matches(" serve http ").count(), 1, "{log}");
    assert!(!log.contains("--stat"), "{log}");
    // The token went in the environment, not in the arguments.
    assert!(!log.contains(token), "{log}");
    // A folder is refused once its parent's listing is kept.
    assert_eq!(core.ask("list", json!({ "path": "drive:gdrive-pessoal" }))["ok"], true);
    let folder = core.ask("driveUrl", json!({ "path": "drive:gdrive-pessoal/Movies" }));
    assert_eq!(folder["ok"], false);
    assert_eq!(core.ask("driveUrl", json!({ "path": "/etc/passwd" }))["ok"], false);
    // Signed out: the server's start fails with the reason.
    ctl(root.path(), &["signedOut", "gdrive-trabalho", "on"]);
    let out = core.ask("driveUrl", json!({ "path": "drive:gdrive-trabalho/Relatorios/Q3 2026.pdf" }));
    assert_eq!(out["error"], "drive:signedOut");
}

#[test]
fn drive_text_and_copies() {
    let root = tempfile::tempdir().unwrap();
    let Some(mut core) = start(root.path()) else { return };
    let text = core.ask("readText", json!({ "path": "drive:gdrive-pessoal/notes/todo.md", "max": 10 }));
    assert_eq!(text["result"], json!({ "text": "todo.md\nto", "truncated": true, "binary": false }));
    let movie = "drive:gdrive-pessoal/Movies/Aftersun (2022).mkv";
    assert_eq!(core.ask("readText", json!({ "path": movie, "max": 10 }))["result"]["binary"], true);

    let pdf = core.ask("driveFetch", json!({ "path": "drive:gdrive-pessoal/RPG/Ficha Kira.pdf" }));
    let local = PathBuf::from(pdf["result"]["path"].as_str().unwrap_or_else(|| panic!("{pdf}")));
    assert!(local.starts_with(root.path().join("run/isla/drive-preview")), "{}", local.display());
    assert_eq!(std::fs::metadata(&local).unwrap().len(), 340 * 1024);
    assert!(calls(root.path()).contains(" copyto --max-transfer 64Mi --cutoff-mode hard "));
    // Not listed yet: `lsjson --stat` refuses it, and a folder, without copying.
    let big = json!({ "path": "drive:gdrive-pessoal/RPG/Tormenta20 Livro Basico.pdf" });
    assert_eq!(core.ask("driveFetch", big.clone())["error"], "drive:tooBig");
    let folder = core.ask("driveFetch", json!({ "path": "drive:gdrive-pessoal/Movies" }));
    assert!(folder["error"].as_str().is_some_and(|e| e.ends_with("is a folder")), "{folder}");
    assert_eq!(calls(root.path()).matches(" --stat ").count(), 3);
    assert_eq!(calls(root.path()).matches("copyto").count(), 1);
    // Listed: refused from the kept listing, without rclone.
    assert_eq!(core.ask("list", json!({ "path": "drive:gdrive-pessoal/RPG" }))["ok"], true);
    assert_eq!(core.ask("driveFetch", big)["error"], "drive:tooBig");
    assert_eq!(calls(root.path()).matches(" --stat ").count(), 3);
    assert_eq!(calls(root.path()).matches("copyto").count(), 1);
}

#[test]
fn the_fake_cuts_a_copy_past_max_transfer() {
    let root = tempfile::tempdir().unwrap();
    let Some(fake) = fake() else { return };
    let to = root.path().join("out/big.pdf");
    let out = Command::new(fake)
        .args(["copyto", "--max-transfer", "64Mi", "--cutoff-mode", "hard"])
        .arg("gdrive-pessoal:RPG/Tormenta20 Livro Basico.pdf")
        .arg(&to)
        .env("ISLA_FAKE_DRIVE", root.path().join("drive"))
        .output()
        .unwrap();
    // As rclone 1.75: exit 8, the reason the core maps to `drive:tooBig`.
    assert_eq!(out.status.code(), Some(8));
    let said = String::from_utf8_lossy(&out.stderr);
    assert!(
        said.contains("ERROR : big.pdf: Failed to copy: max transfer limit reached as set by --max-transfer"),
        "{said}"
    );
    assert!(!to.exists());
}

/// `fake-rclone ctl ARGS` on the state in `root`.
fn ctl(root: &Path, args: &[&str]) {
    let fake = fake().unwrap();
    let status = Command::new(fake).arg("ctl").args(args).env("ISLA_FAKE_DRIVE", root.join("drive")).status();
    assert!(status.unwrap().success());
}
