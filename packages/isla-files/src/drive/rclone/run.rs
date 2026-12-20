// Long rclone commands: the JSON log read line by line, and the stop.

use super::*;

/// Runs a long command, handing each stderr line to `on_line`; once
/// `stop` says so, sends rclone SIGTERM (it ends after a last stats line).
pub fn run_logged<S: AsRef<OsStr>>(
    args: &[S],
    on_line: &mut dyn FnMut(&LogLine),
    stop: &dyn Fn() -> bool,
) -> Ended {
    run_logged_in(&binary(), args, on_line, stop)
}

pub(super) fn run_logged_in<S: AsRef<OsStr>>(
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
