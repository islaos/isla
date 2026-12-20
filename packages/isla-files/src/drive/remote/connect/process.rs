// The sign in process: its start, its events and its end.

use super::*;

/// Removes a new remote that never signed in, and its label.
pub(super) fn forget_remote(remote: &str) {
    let _ = rclone::output(&["config", "delete", remote]);
    let _ = config::update(|config| Ok(config.accounts.remove(remote)));
    super::super::accounts::forget();
}

pub(super) fn event(remote: &str, state: &str, error: &str) {
    crate::proto::event("driveConnect", json!({ "remote": remote, "state": state, "error": error }));
}

/// Starts rclone's sign in for `remote`; a thread waits for it to end.
pub(super) fn sign_in(remote: &str, args: &[String], fresh: bool) -> Result<()> {
    let mut running = lock(&SIGNING_IN);
    if running.contains_key(remote) {
        bail!("already signing in to {remote}");
    }
    let child = rclone::command(args).stdout(Stdio::null()).stderr(Stdio::piped()).spawn()?;
    running.insert(remote.to_owned(), SignIn { pid: child.id(), fresh, cancelled: false });
    drop(running);
    event(remote, "waiting", "");
    let remote = remote.to_owned();
    std::thread::spawn(move || finish(&remote, child));
    Ok(())
}

/// Waits for a sign in and reports how it ended; the entry leaves
/// `SIGNING_IN` only after the last event, so a cancel answers after it.
pub(super) fn finish(remote: &str, mut child: Child) {
    let lines: Vec<LogLine> = child.stderr.take().map_or_else(Vec::new, |stderr| {
        BufReader::new(stderr).lines().map_while(Result::ok).map(|line| LogLine::parse(&line)).collect()
    });
    let status = child.wait();
    let (fresh, cancelled) = lock(&SIGNING_IN).get(remote).map_or((false, false), |s| (s.fresh, s.cancelled));
    if cancelled {
        if fresh {
            forget_remote(remote);
        }
        event(remote, "cancelled", "");
    } else if status.as_ref().is_ok_and(|s| s.success()) {
        super::super::accounts::forget();
        super::super::super::backup::resume_signed_out(remote);
        event(remote, "done", "");
        super::super::about::refresh(remote);
        crate::fs::watch::places_changed();
    } else {
        let errors: Vec<String> = lines.iter().filter(|l| l.is_error()).map(|l| l.msg.clone()).collect();
        let message = errors.last().cloned().unwrap_or_else(|| "sign in failed".into());
        event(remote, "failed", &classify(&errors, &message).to_string());
    }
    lock(&SIGNING_IN).remove(remote);
    ENDED.notify_all();
}
