// Restic runner plumbing: lock files, error mapping and line forwarding.

use super::*;

/// A local repository in `dir` (`repo`, its cache in `cache`) with a
/// test password: the real restic, never the account's or the user's
/// cache.
#[cfg(test)]
pub fn local(dir: &std::path::Path) -> Restic {
    let password_file = dir.join("password");
    std::fs::write(&password_file, "test password").unwrap();
    Restic {
        bin: "restic".into(),
        repository: dir.join("repo").to_string_lossy().into_owned(),
        password_file,
        rclone: None,
        cache: Some(dir.join("cache")),
        init_lock: dir.join("init.lock"),
    }
}

/// Takes the lock file at `path` (made 0600 with its folder), waiting for
/// its holder; held until the file drops.
pub(super) fn lock_waiting(path: &Path) -> std::io::Result<File> {
    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir)?;
    }
    let file = std::fs::OpenOptions::new().write(true).create(true).truncate(false).mode(0o600).open(path)?;
    // SAFETY: plain syscall on a descriptor we own.
    if unsafe { libc::flock(file.as_raw_fd(), libc::LOCK_EX) } != 0 {
        return Err(std::io::Error::last_os_error());
    }
    Ok(file)
}

pub(super) fn cannot_run(error: &std::io::Error) -> Failure {
    Failure::Error(format!("cannot run restic: {error}"))
}

/// Sends `stream`'s lines, as `wrap` makes them, until it closes.
pub(super) fn forward(stream: impl Read + Send + 'static, tx: Sender<Line>, wrap: fn(String) -> Line) {
    std::thread::spawn(move || {
        for line in BufReader::new(stream).lines().map_while(Result::ok) {
            if tx.send(wrap(line)).is_err() {
                break;
            }
        }
    });
}
