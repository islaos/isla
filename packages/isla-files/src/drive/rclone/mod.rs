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

mod run;
pub use run::*;
