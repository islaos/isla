// Restic's repository maker, unlock and long JSON runs.

use super::*;

impl Restic {
    /// Makes the repository unless it exists. Two first runs on one
    /// account would each make one (Drive allows two folders of one name),
    /// so the maker holds `init_lock` and looks again under it.
    pub fn ensure(&self) -> Result<(), Failure> {
        if self.exists()? {
            return Ok(());
        }
        let _held = lock_waiting(&self.init_lock)
            .map_err(|e| Failure::Error(format!("cannot lock {}: {e}", self.init_lock.display())))?;
        if !self.exists()? {
            self.output(&["init", "--json"])?;
        }
        Ok(())
    }

    /// Removes the repository's stale locks (`restic unlock`: those over
    /// 30 minutes old or of a process gone from this machine), never one
    /// a live restic holds; a failure changes nothing.
    pub fn unlock(&self) {
        let _ = self.exec(&["unlock"]);
    }

    /// Runs a long command, handing each stdout line to `on_out`; once
    /// `stop` says so, sends restic SIGINT (it removes its lock and ends).
    pub fn run_json<S: AsRef<OsStr>>(
        &self,
        args: &[S],
        on_out: &mut dyn FnMut(Out),
        stop: &dyn Fn() -> bool,
    ) -> Ended {
        let spawned = self.command(args).stdout(Stdio::piped()).stderr(Stdio::piped()).spawn();
        let mut child = match spawned {
            Ok(child) => child,
            Err(e) => return Ended::Failed(cannot_run(&e)),
        };
        let (tx, rx) = mpsc::channel();
        forward(child.stdout.take().expect("piped"), tx.clone(), Line::Out);
        forward(child.stderr.take().expect("piped"), tx, Line::Err);
        let mut said = Said::default();
        let mut stopping = false;
        loop {
            match rx.recv_timeout(POLL) {
                Ok(Line::Out(line)) => on_out(Out::parse(&line)),
                Ok(Line::Err(line)) => said.note(&line),
                Err(RecvTimeoutError::Timeout) => {}
                Err(RecvTimeoutError::Disconnected) => break,
            }
            if !stopping && stop() {
                stopping = true;
                // SAFETY: plain syscall on our own child's pid.
                unsafe { libc::kill(child.id() as libc::pid_t, libc::SIGINT) };
            }
        }
        match child.wait() {
            _ if stopping || stop() => Ended::Stopped,
            Ok(status) if status.success() => Ended::Done,
            Ok(status) => Ended::Failed(said.failure(status.code(), &format!("restic exited with {status}"))),
            Err(e) => Ended::Failed(Failure::Error(format!("restic: {e}"))),
        }
    }
}
