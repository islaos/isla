//! `workshopWatch`: while the island shows the Workshop, inotify on the
//! libraries' watch set (library::targets: each folder with the names in
//! it that count) and, when a library holds Wallpaper Engine, POLLPRI on
//! /proc/self/mountinfo. A settled burst sends one `workshopChanged`: any
//! inotify change that counts, or a mount change that moved a Wallpaper
//! Engine library's state (Docker's overlay churn moves none, so says
//! nothing). A blocking poll: nothing runs between changes; stopping never
//! waits for the thread, which ends at its next look at the stop pipe.

mod events;
mod round;
#[cfg(test)]
mod tests;

use std::io;
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

use serde_json::json;

use super::library::targets;
use crate::proto;
use round::{Round, Woke};

/// A burst (Steam writing an item: folders, then files, then a rename) is
/// one listing once it has been quiet this long.
const SETTLE: Duration = Duration::from_millis(800);
/// A burst that never goes quiet (a long download) is reported anyway.
const SETTLE_MAX: Duration = Duration::from_secs(5);

/// The running watch: its stop pipe's write end. Its thread is detached.
pub struct Watcher {
    stop: OwnedFd,
}

impl Watcher {
    /// Starts watching the Steam root `root`.
    pub fn start(root: PathBuf) -> io::Result<Watcher> {
        let (read, write) = pipe()?;
        std::thread::spawn(move || {
            if let Err(error) = run(&root, &read) {
                eprintln!("isla-system: workshop watch: {error}");
            }
        });
        Ok(Watcher { stop: write })
    }

    /// Tells the thread to end, without waiting for it: a walk over a slow
    /// or hung drive never holds the caller (the request loop). The thread
    /// sees the byte in its poll or between two folders of a walk, and
    /// sends nothing after it.
    pub fn stop(self) {
        // SAFETY: one byte from a valid buffer to an owned pipe.
        let _ = unsafe { libc::write(self.stop.as_raw_fd(), b"x".as_ptr().cast(), 1) };
    }
}

pub(crate) fn pipe() -> io::Result<(OwnedFd, OwnedFd)> {
    let mut fds = [0; 2];
    // SAFETY: two ints for the call to fill.
    if unsafe { libc::pipe2(fds.as_mut_ptr(), libc::O_CLOEXEC) } < 0 {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: two fresh descriptors nobody else owns.
    Ok(unsafe { (OwnedFd::from_raw_fd(fds[0]), OwnedFd::from_raw_fd(fds[1])) })
}

/// The stop pipe has its byte (a zero timeout poll).
fn stopped(stop: &OwnedFd) -> bool {
    let mut pfd = libc::pollfd { fd: stop.as_raw_fd(), events: libc::POLLIN, revents: 0 };
    // SAFETY: one valid pollfd.
    unsafe { libc::poll(&raw mut pfd, 1, 0) > 0 }
}

/// Waits for a change that counts and lets its burst settle. None when
/// told to stop; else whether a file change counted and whether the
/// mount table moved.
fn burst(round: &mut Round, stop: &OwnedFd) -> io::Result<Option<(bool, bool)>> {
    let (mut files, mut mounts) = loop {
        match round.wait(stop, None)? {
            Woke::Stop => return Ok(None),
            Woke::Change { files, mounts } if files || mounts => break (files, mounts),
            _ => {}
        }
    };
    let start = Instant::now();
    while start.elapsed() < SETTLE_MAX {
        match round.wait(stop, Some(SETTLE))? {
            Woke::Stop => return Ok(None),
            Woke::Timeout => break,
            Woke::Change { files: f, mounts: m } => (files, mounts) = (files || f, mounts || m),
        }
    }
    Ok(Some((files, mounts)))
}

/// Watch, wait for a settled burst, then (the old round dropped first, so
/// at most one set of watches is held) watch the new set before telling
/// the island: whatever changes while it lists again is seen. A burst of
/// mount changes alone that left every Wallpaper Engine library's state as
/// it was keeps the round and says nothing.
fn run(root: &Path, stop: &OwnedFd) -> io::Result<()> {
    let check = || stopped(stop);
    let mut round = Round::new(targets::targets(root, &check))?;
    loop {
        let Some((files, _mounts)) = burst(&mut round, stop)? else { return Ok(()) };
        if !files && targets::states(root) == round.states {
            continue;
        }
        drop(round);
        let set = targets::targets(root, &check);
        if stopped(stop) {
            return Ok(());
        }
        round = Round::new(set)?;
        proto::event("workshopChanged", json!({}));
    }
}
