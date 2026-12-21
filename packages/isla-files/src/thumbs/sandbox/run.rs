//! Runs one tool in the sandbox on one file, bounded in time and output.
//!
//! Hands the file over as an fd, starts bubblewrap in the systemd scope
//! when there is one, and tells a tool that failed from a sandbox that
//! never started.

use std::cell::Cell;
use std::ffi::OsString;
use std::fs::File;
use std::io::{self, Read};
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, ExitStatus, Stdio};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use anyhow::anyhow;

use super::input::open_input;
use super::{INPUT_FD, JAIL_PATH, OUTPUT_FD, OWN_TOOL, STATUS_FD, Sandbox, fonts_dir, scope, store_tool};
use crate::thumbs::Failure;

/// The time one file's thumbnail may take, every tool run on it together.
const FILE_BUDGET: Duration = Duration::from_secs(15);
/// No run starts with less than this left of the budget.
const MIN_RUN: Duration = Duration::from_secs(2);
/// Cap on what a tool may print, far above any real thumbnail.
const MAX_TOOL_OUTPUT: u64 = 16 * 1024 * 1024;
const MAX_TOOL_LOG: u64 = 64 * 1024;

/// One file's time budget (`FILE_BUDGET` from its first run), and whether
/// any run on it got as far as the jail's `J`.
pub(in crate::thumbs) struct Deadline {
    end: Instant,
    jailed: Cell<bool>,
}

impl Deadline {
    pub(in crate::thumbs) fn per_file() -> Deadline {
        Deadline { end: Instant::now() + FILE_BUDGET, jailed: Cell::new(false) }
    }

    /// Why no further run starts: under `MIN_RUN` left. Spent by a tool
    /// that ran (a `J`) it is the file's doing, `Broken`, so a hostile file
    /// gets its fail marker instead of running again on every visit; spent
    /// before any jail answered, it is the sandbox's, `Skip`.
    fn spent(&self, tool: &str) -> Option<Failure> {
        if self.end.saturating_duration_since(Instant::now()) >= MIN_RUN {
            None
        } else if self.jailed.get() {
            Some(Failure::Broken(anyhow!("{tool}: the file's time budget ran out")))
        } else {
            Some(Failure::Skip("the sandbox did not start in time".into()))
        }
    }
}

/// One tool run: `tool` (a name on `PATH`) with `args`, reading `input`
/// on `INPUT_FD`, killed at `deadline`. `fonts` binds the system's
/// fontconfig (pdftoppm).
pub(in crate::thumbs) struct Job<'a> {
    pub tool: &'static str,
    pub args: Vec<OsString>,
    pub input: &'a Path,
    pub fonts: bool,
    pub deadline: &'a Deadline,
}

/// What became of a run.
enum Finished {
    Exited(ExitStatus, Vec<u8>, Vec<u8>),
    TimedOut,
    Lost(io::Error),
}

impl Job<'_> {
    /// The tool's stdout. A sandbox that cannot start (no bubblewrap, no
    /// user namespaces, no Landlock) is a `Skip`, as is a tool that is not
    /// installed; a tool that fails or runs past the deadline is `Broken`.
    pub(in crate::thumbs) fn run(&self) -> Result<Vec<u8>, Failure> {
        let sandbox = Sandbox::global().map_err(|why| Failure::Skip(why.into()))?;
        sandbox.run(self)
    }
}

impl Sandbox {
    pub(super) fn run(&self, job: &Job) -> Result<Vec<u8>, Failure> {
        // The image decoder is this binary, bound at `JAIL_PATH`.
        let tool = if job.tool == OWN_TOOL {
            PathBuf::from(JAIL_PATH)
        } else {
            store_tool(job.tool).map_err(Failure::Skip)?
        };
        if let Some(spent) = job.deadline.spent(job.tool) {
            return Err(spent);
        }
        let input = open_input(job.input)
            .and_then(raise)
            .map_err(|e| Failure::Broken(anyhow!("cannot open the file: {e}")))?;
        let no_pipe = |e: io::Error| Failure::Skip(format!("no pipe: {e}"));
        let (status_read, status_write) = pipe(libc::O_NONBLOCK).map_err(no_pipe)?;
        let (output_read, output_write) = pipe(0).map_err(no_pipe)?;
        let fonts = if job.fonts { fonts_dir() } else { None };
        let mut argv = scope::prefix();
        argv.push(self.bwrap.clone().into_os_string());
        argv.extend(self.argv(&tool, &job.args, fonts.as_deref()));
        let mut cmd = Command::new(&argv[0]);
        cmd.args(&argv[1..]).stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::piped());
        let fds = [input.as_raw_fd(), status_write.as_raw_fd(), output_write.as_raw_fd()];
        // SAFETY: hand_over makes only async-signal-safe syscalls.
        unsafe {
            cmd.pre_exec(move || hand_over(fds));
        }
        let child = cmd.spawn().map_err(|e| Failure::Skip(format!("cannot start bubblewrap: {e}")))?;
        drop((input, status_write, output_write));
        let finished = wait(child, File::from(output_read), job.deadline.end);
        let status = read_status(status_read);
        if status.first() == Some(&b'J') {
            job.deadline.jailed.set(true);
        }
        judge(job.tool, finished, &status)
    }
}

mod plumbing;
use plumbing::*;
