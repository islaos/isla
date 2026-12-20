// A run's plumbing: fd hand over, pipes, waiting, draining and judging.

use super::*;

/// In the child, before bubblewrap: the file, the status pipe and the
/// output pipe on `INPUT_FD`, `STATUS_FD` and `OUTPUT_FD` (dup2 clears
/// close-on-exec on the copies; the sources are all above them, so none
/// overwrites another's), and every other fd closed on exec, so no
/// descriptor a library leaked reaches the sandbox.
pub(super) fn hand_over([input, status, output]: [i32; 3]) -> io::Result<()> {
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
pub(super) fn pipe(flags: libc::c_int) -> io::Result<(OwnedFd, OwnedFd)> {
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
pub(super) fn raise(fd: OwnedFd) -> io::Result<OwnedFd> {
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
pub(super) fn wait(mut child: Child, output: File, end: Instant) -> Finished {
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

pub(super) fn drain(pipe: Option<impl Read + Send + 'static>, cap: u64) -> JoinHandle<Vec<u8>> {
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
pub(super) fn read_status(fd: OwnedFd) -> Vec<u8> {
    let mut status = Vec::new();
    let _ = File::from(fd).take(16).read_to_end(&mut status);
    status
}

/// The tool's output, or why there is none. Without the jail's `J` the
/// tool never ran: the sandbox did not start, which is never the file's
/// fault.
pub(super) fn judge(tool: &str, finished: Finished, status: &[u8]) -> Result<Vec<u8>, Failure> {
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
