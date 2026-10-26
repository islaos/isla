//! An API key in the user's keyring through secret-tool: looked up, probed,
//! stored and cleared under one `service` attribute. The key travels on
//! stdin only, never argv, logs or files.

use std::io::{Read, Write};
use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

const LIMIT: Duration = Duration::from_secs(20);

/// One area's key: its `service` attribute, its label and its shape.
pub struct Keyring {
    pub service: &'static str,
    pub label: &'static str,
    pub valid: fn(&str) -> bool,
}

impl Keyring {
    /// The stored key, when there is a valid one.
    pub fn lookup(&self, tool: &str) -> Option<String> {
        let done = self.run(tool, &["lookup"], None).ok()?;
        let key = String::from_utf8(done.out).ok()?.trim().to_string();
        (done.ok && (self.valid)(&key)).then_some(key)
    }

    /// Whether a keyring answers, and whether it holds a valid key.
    /// secret-tool exits 1 both when nothing is stored and when no Secret
    /// Service runs; only the second writes an error, so stderr tells them
    /// apart.
    pub fn probe(&self, tool: &str) -> Result<bool, String> {
        let done = self.run(tool, &["lookup"], None)?;
        if done.ok {
            let key = String::from_utf8(done.out).unwrap_or_default();
            return Ok((self.valid)(key.trim()));
        }
        if done.complained { Err("no keyring is running".into()) } else { Ok(false) }
    }

    pub fn store(&self, tool: &str, key: &str) -> Result<(), String> {
        let args = ["store", "--label", self.label];
        let ok = self.run(tool, &args, Some(key.as_bytes()))?.ok;
        if ok { Ok(()) } else { Err("secret-tool store failed".into()) }
    }

    pub fn clear(&self, tool: &str) -> Result<(), String> {
        if self.run(tool, &["clear"], None)?.ok { Ok(()) } else { Err("secret-tool clear failed".into()) }
    }

    /// Runs `tool ARGS service SERVICE` with `input` on stdin (else an
    /// empty stdin), killed after 20 s.
    fn run(&self, tool: &str, args: &[&str], input: Option<&[u8]>) -> Result<Done, String> {
        let mut child = Command::new(tool)
            .args(args)
            .args(["service", self.service])
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .map_err(|error| format!("secret-tool: {error}"))?;
        let mut stdin = child.stdin.take().expect("piped stdin");
        let mut stdout = child.stdout.take().expect("piped stdout");
        let mut stderr = child.stderr.take().expect("piped stderr");
        let input = input.map(<[u8]>::to_vec);
        let writer = std::thread::spawn(move || {
            if let Some(input) = input {
                let _ = stdin.write_all(&input);
            }
        });
        let reader = std::thread::spawn(move || {
            let mut out = Vec::new();
            let _ = stdout.read_to_end(&mut out);
            out
        });
        let errors = std::thread::spawn(move || {
            let mut err = Vec::new();
            let _ = stderr.read_to_end(&mut err);
            !err.iter().all(u8::is_ascii_whitespace)
        });
        let start = Instant::now();
        let status = loop {
            match child.try_wait() {
                Ok(Some(status)) => break status,
                Ok(None) if start.elapsed() < LIMIT => std::thread::sleep(Duration::from_millis(50)),
                _ => {
                    let _ = child.kill();
                    let _ = child.wait();
                    return Err("secret-tool timed out".into());
                }
            }
        };
        let _ = writer.join();
        let out = reader.join().unwrap_or_default();
        let complained = errors.join().unwrap_or(true);
        Ok(Done { ok: status.success(), out, complained })
    }
}

/// How a secret-tool run ended: its success, its stdout, and whether it
/// wrote anything on stderr (whose words are dropped: they may quote input).
struct Done {
    ok: bool,
    out: Vec<u8>,
    complained: bool,
}
