//! inotify through libc: adding watches, and reading the queued events
//! into the labels with pending changes.

use std::ffi::CString;
use std::os::fd::AsRawFd;
use std::os::unix::ffi::OsStrExt;
use std::path::Path;
use std::time::Instant;

use super::{BOOKMARKS, Pending, State, Watcher};
use crate::fs::sys::lock;

const MASK: u32 = libc::IN_CREATE
    | libc::IN_DELETE
    | libc::IN_MOVED_FROM
    | libc::IN_MOVED_TO
    | libc::IN_CLOSE_WRITE
    | libc::IN_MODIFY
    | libc::IN_ATTRIB
    | libc::IN_DELETE_SELF
    | libc::IN_MOVE_SELF
    | libc::IN_ONLYDIR;

pub(super) fn add_watch(fd: i32, path: &Path) -> Option<i32> {
    let c = CString::new(path.as_os_str().as_bytes()).ok()?;
    // SAFETY: `fd` is our inotify descriptor and `c` a valid C string.
    let wd = unsafe { libc::inotify_add_watch(fd, c.as_ptr(), MASK) };
    (wd >= 0).then_some(wd)
}

/// Notes a change of `label` seen at `now`.
fn touch(pending: &mut Pending, label: &str, now: Instant) {
    pending.entry(label.to_owned()).or_insert((now, now)).1 = now;
}

/// Notes a change of `label`; true for the bookmarks', which the places
/// report instead.
fn note(pending: &mut Pending, label: &str, now: Instant) -> bool {
    if label == BOOKMARKS {
        return true;
    }
    touch(pending, label, now);
    false
}

/// Applies one event about `name` (empty for the directory itself).
fn apply(state: &mut State, pending: &mut Pending, event: &libc::inotify_event, name: &[u8], now: Instant) {
    let mut places = false;
    if event.mask & libc::IN_Q_OVERFLOW != 0 {
        // Events were lost: everything may have changed.
        for label in state.labels.values().flatten() {
            places |= note(pending, label, now);
        }
    } else if event.mask & libc::IN_IGNORED != 0 {
        // The directory is gone; its watch went with it.
        if let Some(labels) = state.labels.remove(&event.wd) {
            for label in labels {
                places |= note(pending, &label, now);
            }
            state.user.retain(|_, wd| *wd != event.wd);
            state.trash.retain(|_, wd| *wd != event.wd);
            state.bookmarks.retain(|wd| *wd != event.wd);
        }
    } else {
        // For the bookmarks: their file or directory, or a watched
        // directory moved or deleted (gtk-3.0 swapped for another).
        let moved = event.mask & (libc::IN_MOVE_SELF | libc::IN_DELETE_SELF) != 0;
        let ours = moved || state.bookmark_names.iter().any(|n| n == name);
        for label in state.labels.get(&event.wd).into_iter().flatten() {
            if label != BOOKMARKS {
                touch(pending, label, now);
            } else if ours {
                places = true;
            }
        }
    }
    if places {
        state.places_dirty.get_or_insert(now);
    }
}

/// Reads every queued event, marking the labels they concern as pending.
pub(super) fn read_events(watcher: &Watcher, buf: &mut [u8], pending: &mut Pending) {
    let header = std::mem::size_of::<libc::inotify_event>();
    loop {
        // SAFETY: reads into a live buffer of the given length.
        let n = unsafe { libc::read(watcher.fd.as_raw_fd(), buf.as_mut_ptr().cast(), buf.len()) };
        if n <= 0 {
            return;
        }
        let n = n as usize;
        let now = Instant::now();
        let mut state = lock(&watcher.state);
        let mut at = 0;
        while at + header <= n {
            // SAFETY: the kernel wrote a whole event header here; read it
            // unaligned since the buffer is plain bytes.
            let event: libc::inotify_event = unsafe { std::ptr::read_unaligned(buf.as_ptr().add(at).cast()) };
            let end = (at + header + event.len as usize).min(n);
            // The name is NUL padded.
            let name = buf[at + header..end].split(|&b| b == 0).next().unwrap_or_default();
            apply(&mut state, pending, &event, name, now);
            at = end;
        }
    }
}
