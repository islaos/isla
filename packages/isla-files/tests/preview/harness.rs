// The core process the test talks to.

use super::*;

pub(super) struct Core {
    child: Child,
    stdin: ChildStdin,
    stdout: BufReader<ChildStdout>,
    next: u64,
}

impl Core {
    pub(super) fn start(root: &Path, fake: &Path) -> Core {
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
    pub(super) fn ask(&mut self, cmd: &str, args: Value) -> Value {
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
