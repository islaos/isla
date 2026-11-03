//! The watcher thread: waits on inotify, the wake eventfd and mountinfo,
//! then reports `dirChanged`, `placesChanged` and `driveBackupsChanged`
//! once changes settle.

use std::fs::File;
use std::os::fd::AsRawFd;
use std::time::{Duration, Instant};

use serde_json::json;

use super::{Pending, TRASH, WATCHER, Watcher, inotify, refresh_bookmarks, refresh_drive, refresh_trash};
use crate::fs::sys::lock;

/// Quiet time before a burst of changes is reported.
const DEBOUNCE: Duration = Duration::from_millis(150);
/// A directory that never goes quiet (a long copy) still reports this often.
const MAX_DELAY: Duration = Duration::from_millis(1000);
const PLACES_DEBOUNCE: Duration = Duration::from_millis(300);
const DRIVE_DEBOUNCE: Duration = Duration::from_millis(200);

pub(super) fn run() {
    let watcher = WATCHER.get().expect("started");
    let mountinfo = File::open("/proc/self/mountinfo").ok();
    let mut pending = Pending::new();
    let mut buf = vec![0u8; 64 * 1024];
    loop {
        let fds = wait(watcher, mountinfo.as_ref(), timeout(watcher, &pending));
        if fds[0].revents & libc::POLLIN != 0 {
            inotify::read_events(watcher, &mut buf, &mut pending);
        }
        if fds[1].revents & libc::POLLIN != 0 {
            clear_wake(watcher);
        }
        if fds.get(2).is_some_and(|f| f.revents & (libc::POLLPRI | libc::POLLERR) != 0) {
            // The kernel flags mountinfo until it is read again.
            if let Some(file) = &mountinfo {
                drain(file);
            }
            watcher.mark_places();
        }
        let now = Instant::now();
        report_dirs(watcher, &mut pending, now);
        report_places(watcher, now);
        report_drive(watcher, now);
    }
}

/// Milliseconds the loop may sleep before a report is due, -1 for none.
fn timeout(watcher: &Watcher, pending: &Pending) -> i32 {
    let now = Instant::now();
    let (places_at, drive_at) = {
        let state = lock(&watcher.state);
        (state.places_dirty.map(|t| t + PLACES_DEBOUNCE), state.drive_dirty.map(|t| t + DRIVE_DEBOUNCE))
    };
    let next = pending
        .values()
        .map(|(first, last)| (*last + DEBOUNCE).min(*first + MAX_DELAY))
        .chain(places_at)
        .chain(drive_at)
        .min();
    next.map_or(-1, |at| at.saturating_duration_since(now).as_millis().min(60_000) as i32)
}

/// Polls inotify, the wake eventfd and mountinfo (when open) for up to
/// `timeout` milliseconds; returns them with what happened.
fn wait(watcher: &Watcher, mountinfo: Option<&File>, timeout: i32) -> Vec<libc::pollfd> {
    let mut fds = vec![
        libc::pollfd { fd: watcher.fd.as_raw_fd(), events: libc::POLLIN, revents: 0 },
        libc::pollfd { fd: watcher.wake.as_raw_fd(), events: libc::POLLIN, revents: 0 },
    ];
    if let Some(file) = mountinfo {
        fds.push(libc::pollfd { fd: file.as_raw_fd(), events: libc::POLLPRI, revents: 0 });
    }
    // SAFETY: `fds` is a live array of pollfd of the given length.
    let n = unsafe { libc::poll(fds.as_mut_ptr(), fds.len() as libc::nfds_t, timeout) };
    if n < 0 && std::io::Error::last_os_error().raw_os_error() != Some(libc::EINTR) {
        std::thread::sleep(Duration::from_millis(100));
    }
    fds
}

fn clear_wake(watcher: &Watcher) {
    let mut count = [0u8; 8];
    // SAFETY: reads 8 bytes into a live buffer from our eventfd.
    unsafe { libc::read(watcher.wake.as_raw_fd(), count.as_mut_ptr().cast(), 8) };
}

fn drain(file: &File) {
    use std::io::{Read, Seek};
    let mut file = file;
    let _ = file.seek(std::io::SeekFrom::Start(0));
    let mut sink = Vec::new();
    let _ = file.read_to_end(&mut sink);
}

/// Sends `dirChanged` for every label whose changes settled by `now`.
fn report_dirs(watcher: &Watcher, pending: &mut Pending, now: Instant) {
    let due: Vec<String> = pending
        .iter()
        .filter(|(_, (first, last))| now >= *last + DEBOUNCE || now >= *first + MAX_DELAY)
        .map(|(label, _)| label.clone())
        .collect();
    for label in due {
        pending.remove(&label);
        crate::proto::event("dirChanged", json!({ "path": label }));
        if label == TRASH {
            // The trash place shows whether it holds anything.
            watcher.mark_places();
        }
    }
}

/// Sends `placesChanged` once the places settled by `now`.
fn report_places(watcher: &Watcher, now: Instant) {
    let due = {
        let mut state = lock(&watcher.state);
        match state.places_dirty {
            Some(at) if now >= at + PLACES_DEBOUNCE => {
                state.places_dirty = None;
                true
            }
            _ => false,
        }
    };
    if due {
        refresh_trash();
        refresh_bookmarks();
        crate::proto::event("placesChanged", json!({}));
    }
}

/// Sends `driveBackupsChanged` once Drive's backups were quiet for
/// `DRIVE_DEBOUNCE`.
fn report_drive(watcher: &Watcher, now: Instant) {
    let due = {
        let mut state = lock(&watcher.state);
        match state.drive_dirty {
            Some(at) if now >= at + DRIVE_DEBOUNCE => {
                state.drive_dirty = None;
                true
            }
            _ => false,
        }
    };
    if due {
        refresh_drive();
        crate::drive::backups_changed();
    }
}
