//! Running rclone (`ISLA_RCLONE`, else `rclone` on PATH): short commands
//! whose stdout is the answer, and long ones whose JSON log on stderr
//! reports progress, with a stop that ends them.

mod failure;
mod log;
#[cfg(test)]
mod tests;

use std::ffi::{OsStr, OsString};
use std::io::{BufRead, BufReader};
use std::process::{Command, Stdio};
use std::sync::mpsc::{self, RecvTimeoutError};
use std::time::Duration;

pub use failure::{Failure, classify};
pub use log::{LogLine, Stats, Transfer};

/// The flags every copy or sync passes so its progress can be read.
pub const PROGRESS_FLAGS: &[&str] =
    &["--use-json-log", "--stats", "1s", "--stats-log-level", "NOTICE", "-v", "--drive-stop-on-upload-limit"];

/// How often a long command checks whether it should stop.
const POLL: Duration = Duration::from_millis(200);

/// The rclone binary: `ISLA_RCLONE` (the sandbox's fake), else `rclone`.
pub fn binary() -> OsString {
    std::env::var_os("ISLA_RCLONE").filter(|bin| !bin.is_empty()).unwrap_or_else(|| "rclone".into())
}

/// `rclone ARGS` with stdin closed.
pub fn command<S: AsRef<OsStr>>(args: &[S]) -> Command {
    command_in(&binary(), args)
}

fn command_in<S: AsRef<OsStr>>(bin: &OsStr, args: &[S]) -> Command {
    let mut cmd = Command::new(bin);
    cmd.args(args).stdin(Stdio::null());
    cmd
}

/// Runs a short command and returns its stdout.
pub fn output<S: AsRef<OsStr>>(args: &[S]) -> Result<String, Failure> {
    output_in(&binary(), args)
}

fn output_in<S: AsRef<OsStr>>(bin: &OsStr, args: &[S]) -> Result<String, Failure> {
    output_bytes_in(bin, args).map(|bytes| String::from_utf8_lossy(&bytes).into_owned())
}

/// Runs a short command and returns its stdout as bytes (`cat`).
pub fn output_bytes<S: AsRef<OsStr>>(args: &[S]) -> Result<Vec<u8>, Failure> {
    output_bytes_in(&binary(), args)
}

fn output_bytes_in<S: AsRef<OsStr>>(bin: &OsStr, args: &[S]) -> Result<Vec<u8>, Failure> {
    let out =
        command_in(bin, args).output().map_err(|e| Failure::Error(format!("cannot run rclone: {e}")))?;
    if out.status.success() {
        return Ok(out.stdout);
    }
    Err(failure_of(
        String::from_utf8_lossy(&out.stderr).lines(),
        &format!("rclone exited with {}", out.status),
    ))
}

/// The failure that stderr `lines` report; `otherwise` when none says why.
pub fn failure_of<'a>(lines: impl IntoIterator<Item = &'a str>, otherwise: &str) -> Failure {
    let mut errors = Errors::default();
    lines.into_iter().for_each(|line| errors.note(&LogLine::parse(line)));
    errors.failure(otherwise)
}

/// How a long command ended.
#[derive(Debug, PartialEq)]
pub enum Ended {
    Done,
    Stopped,
    Failed(Failure),
}

/// The error lines of a command, for its failure.
#[derive(Default)]
struct Errors {
    texts: Vec<String>,
    /// The last JSON error line (`Failed to copy: ...` ends a run).
    last_logged: String,
    /// The first plain one (a usage error leads, its help follows).
    first_plain: String,
}

impl Errors {
    fn note(&mut self, line: &LogLine) {
        if !line.is_error() {
            return;
        }
        self.texts.push(line.msg.clone());
        if !line.level.is_empty() {
            line.msg.clone_into(&mut self.last_logged);
        } else if self.first_plain.is_empty() {
            line.msg.clone_into(&mut self.first_plain);
        }
    }

    fn failure(&self, otherwise: &str) -> Failure {
        let message = [&self.last_logged, &self.first_plain].into_iter().find(|m| !m.is_empty());
        classify(&self.texts, message.map_or(otherwise, String::as_str))
    }
}

/// Runs a long command, handing each stderr line to `on_line`; once
/// `stop` says so, sends rclone SIGTERM (it ends after a last stats line).
pub fn run_logged<S: AsRef<OsStr>>(
    args: &[S],
    on_line: &mut dyn FnMut(&LogLine),
    stop: &dyn Fn() -> bool,
) -> Ended {
    run_logged_in(&binary(), args, on_line, stop)
}

fn run_logged_in<S: AsRef<OsStr>>(
    bin: &OsStr,
    args: &[S],
    on_line: &mut dyn FnMut(&LogLine),
    stop: &dyn Fn() -> bool,
) -> Ended {
    let spawned = command_in(bin, args).stdout(Stdio::null()).stderr(Stdio::piped()).spawn();
    let mut child = match spawned {
        Ok(child) => child,
        Err(e) => return Ended::Failed(Failure::Error(format!("cannot run rclone: {e}"))),
    };
    let stderr = child.stderr.take().expect("piped");
    let (tx, rx) = mpsc::channel();
    std::thread::spawn(move || {
        for line in BufReader::new(stderr).lines().map_while(Result::ok) {
            if tx.send(line).is_err() {
                break;
            }
        }
    });
    let mut errors = Errors::default();
    let mut stopping = false;
    loop {
        match rx.recv_timeout(POLL) {
            Ok(line) => {
                let line = LogLine::parse(&line);
                errors.note(&line);
                on_line(&line);
            }
            Err(RecvTimeoutError::Timeout) => {}
            Err(RecvTimeoutError::Disconnected) => break,
        }
        if !stopping && stop() {
            stopping = true;
            // SAFETY: plain syscall on our own child's pid.
            unsafe { libc::kill(child.id() as libc::pid_t, libc::SIGTERM) };
        }
    }
    // A stop asked as the output closed (the whole group got SIGTERM) is
    // still a stop, not rclone's failure.
    match child.wait() {
        _ if stopping || stop() => Ended::Stopped,
        Ok(status) if status.success() => Ended::Done,
        Ok(status) => Ended::Failed(errors.failure(&format!("rclone exited with {status}"))),
        Err(e) => Ended::Failed(Failure::Error(format!("rclone: {e}"))),
    }
}
