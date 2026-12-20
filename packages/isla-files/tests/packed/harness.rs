// The core process the test talks to.

use super::*;

pub(super) struct Core {
    child: Child,
    stdin: ChildStdin,
    stdout: BufReader<ChildStdout>,
    next: u64,
}

impl Core {
    pub(super) fn start(root: &Path, password: &str) -> Core {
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
    pub(super) fn ask(&mut self, cmd: &str, mut req: Value) -> Value {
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
