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
use std::path::Path;
use std::process::{Child, Command, ExitStatus, Stdio};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use anyhow::anyhow;

use super::input::open_input;
use super::{INPUT_FD, OUTPUT_FD, STATUS_FD, Sandbox, fonts_dir, scope, store_tool};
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
        let tool = store_tool(job.tool).map_err(Failure::Skip)?;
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

/// In the child, before bubblewrap: the file, the status pipe and the
/// output pipe on `INPUT_FD`, `STATUS_FD` and `OUTPUT_FD` (dup2 clears
/// close-on-exec on the copies; the sources are all above them, so none
/// overwrites another's), and every other fd closed on exec, so no
/// descriptor a library leaked reaches the sandbox.
fn hand_over([input, status, output]: [i32; 3]) -> io::Result<()> {
    // SAFETY: plain syscalls on fds this child owns.
    let ok = unsafe {
        libc::dup2(input, INPUT_FD) == INPUT_FD
            && libc::dup2(status, STATUS_FD) == STATUS_FD
            && libc::dup2(output, OUTPUT_FD) == OUTPUT_FD
            && libc::close_range(OUTPUT_FD as u32 + 1, u32::MAX, libc::CLOSE_RANGE_CLOEXEC as i32) == 0
    };
    if ok { Ok(()) } else { Err(io::Error::last_os_error()) }
}

/// A pipe with `flags` on both ends (close-on-exec always), its write end
/// raised above the fds `hand_over` fills.
fn pipe(flags: libc::c_int) -> io::Result<(OwnedFd, OwnedFd)> {
    let mut fds = [0; 2];
    // SAFETY: pipe2 fills both fds on success.
    if unsafe { libc::pipe2(fds.as_mut_ptr(), libc::O_CLOEXEC | flags) } != 0 {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: both fds are ours.
    let (read, write) = unsafe { (OwnedFd::from_raw_fd(fds[0]), OwnedFd::from_raw_fd(fds[1])) };
    Ok((read, raise(write)?))
}

/// A close-on-exec copy of `fd` numbered 10 or above.
fn raise(fd: OwnedFd) -> io::Result<OwnedFd> {
    // SAFETY: F_DUPFD_CLOEXEC on a valid fd returns a new one or -1.
    let high = unsafe { libc::fcntl(fd.as_raw_fd(), libc::F_DUPFD_CLOEXEC, 10) };
    if high < 0 {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: fcntl just returned this fd to us.
    Ok(unsafe { OwnedFd::from_raw_fd(high) })
}

/// Waits for bubblewrap with the output and stderr drained on their own
/// threads, so a chatty tool never blocks on a full pipe; kills it at the
/// file's deadline (`--die-with-parent` takes the tool along).
fn wait(mut child: Child, output: File, end: Instant) -> Finished {
    let stdout = drain(Some(output), MAX_TOOL_OUTPUT);
    let stderr = drain(child.stderr.take(), MAX_TOOL_LOG);
    let status = loop {
        match child.try_wait() {
            Ok(Some(status)) => break status,
            Ok(None) if Instant::now() < end => std::thread::sleep(Duration::from_millis(20)),
            other => {
                let _ = child.kill();
                let _ = child.wait();
                return other.err().map_or(Finished::TimedOut, Finished::Lost);
            }
        }
    };
    Finished::Exited(status, stdout.join().unwrap_or_default(), stderr.join().unwrap_or_default())
}

fn drain(pipe: Option<impl Read + Send + 'static>, cap: u64) -> JoinHandle<Vec<u8>> {
    std::thread::spawn(move || {
        let mut data = Vec::new();
        if let Some(pipe) = pipe {
            let _ = pipe.take(cap).read_to_end(&mut data);
        }
        data
    })
}

/// What the jail wrote: `J` once it was applied, then `E` if the exec
/// failed. Every writer is gone by now (the jail's end closes on exec).
fn read_status(fd: OwnedFd) -> Vec<u8> {
    let mut status = Vec::new();
    let _ = File::from(fd).take(16).read_to_end(&mut status);
    status
}

/// The tool's output, or why there is none. Without the jail's `J` the
/// tool never ran: the sandbox did not start, which is never the file's
/// fault.
fn judge(tool: &str, finished: Finished, status: &[u8]) -> Result<Vec<u8>, Failure> {
    let first = |err: &[u8]| String::from_utf8_lossy(err).lines().next().unwrap_or("").trim().to_owned();
    match (status, finished) {
        (b"J", Finished::Exited(code, out, _)) if code.success() => Ok(out),
        (b"J", Finished::Exited(code, _, err)) => {
            Err(Failure::Broken(anyhow!("{tool} failed ({code}): {}", first(&err))))
        }
        (b"J", Finished::TimedOut) => Err(Failure::Broken(anyhow!("{tool} timed out"))),
        (b"JE", Finished::Exited(_, _, err)) => {
            Err(Failure::Skip(format!("cannot run {tool} in the sandbox: {}", first(&err))))
        }
        (_, Finished::Exited(_, _, err)) => {
            Err(Failure::Skip(format!("the sandbox did not start: {}", first(&err))))
        }
        (_, Finished::TimedOut) => Err(Failure::Skip("the sandbox did not start in time".into())),
        (_, Finished::Lost(error)) => Err(Failure::Skip(format!("waiting for the sandbox: {error}"))),
    }
}
