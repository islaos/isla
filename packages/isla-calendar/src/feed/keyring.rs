//! The secret iCal address in the user's keyring, through `secret-tool`
//! (attribute `isla-calendar=<email>`).

use std::io::{Read, Write};
use std::process::{Child, Command, Stdio};
use std::time::{Duration, Instant};

use crate::proto::Failure;

const ATTRIBUTE: &str = "isla-calendar";
/// A keyring that never answers (no Secret Service) must not hang a thread.
const TIMEOUT: Duration = Duration::from_secs(10);

pub fn store(email: &str, url: &str) -> Result<(), Failure> {
    let label = "--label=Isla calendar ICS";
    let mut child = spawn(&["store", label, ATTRIBUTE, email])?;
    if let Some(mut stdin) = child.stdin.take() {
        stdin
            .write_all(url.as_bytes())
            .map_err(|error| Failure::new("http", format!("secret-tool: {error}")))?;
    }
    match finish(child)? {
        (true, _) => Ok(()),
        (false, _) => {
            Err(Failure::new("http", "secret-tool could not store the address (is a keyring running?)"))
        }
    }
}

pub fn lookup(email: &str) -> Option<String> {
    let child = spawn(&["lookup", ATTRIBUTE, email]).ok()?;
    match finish(child) {
        Ok((true, out)) => Some(out.trim().to_owned()).filter(|url| !url.is_empty()),
        _ => None,
    }
}

pub fn clear(email: &str) {
    if let Ok(child) = spawn(&["clear", ATTRIBUTE, email]) {
        let _ = finish(child);
    }
}

fn spawn(args: &[&str]) -> Result<Child, Failure> {
    Command::new("secret-tool")
        .args(args)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .spawn()
        .map_err(|error| Failure::new("http", format!("secret-tool: {error}")))
}

/// `(success, stdout)`, killing the tool past the timeout.
fn finish(mut child: Child) -> Result<(bool, String), Failure> {
    drop(child.stdin.take());
    let deadline = Instant::now() + TIMEOUT;
    let status = loop {
        match child.try_wait() {
            Ok(Some(status)) => break status,
            Ok(None) if Instant::now() < deadline => std::thread::sleep(Duration::from_millis(20)),
            _ => {
                let _ = child.kill();
                let _ = child.wait();
                return Err(Failure::new("http", "secret-tool did not answer"));
            }
        }
    };
    let mut out = String::new();
    if let Some(mut stdout) = child.stdout.take() {
        let _ = stdout.read_to_string(&mut out);
    }
    Ok((status.success(), out))
}
