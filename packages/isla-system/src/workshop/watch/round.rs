//! One round of the library watch: the inotify watches, the mount table,
//! and the wait that tells what woke it.

use std::collections::HashMap;
use std::ffi::CString;
use std::fs::File;
use std::io::{self, Seek, SeekFrom};
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::ffi::OsStrExt;
use std::path::Path;
use std::time::Duration;

use crate::workshop::library::targets::Targets;

const MASK: u32 = libc::IN_CREATE
    | libc::IN_DELETE
    | libc::IN_MOVED_TO
    | libc::IN_MOVED_FROM
    | libc::IN_CLOSE_WRITE
    | libc::IN_DELETE_SELF
    | libc::IN_MOVE_SELF
    | libc::IN_UNMOUNT
    | libc::IN_ONLYDIR
    | libc::IN_DONT_FOLLOW;

/// What one wait saw.
#[derive(Debug, PartialEq)]
pub(super) enum Woke {
    Stop,
    Timeout,
    /// `files`: an inotify change that counts; `mounts`: the mount table.
    Change {
        files: bool,
        mounts: bool,
    },
}

/// The watches of one round: an inotify fd with each watch's names that
/// count, the mount table, and the states the set was taken with.
pub(super) struct Round {
    pub(super) inotify: OwnedFd,
    pub(super) only: HashMap<i32, Vec<String>>,
    pub(super) mounts: Option<File>,
    pub(super) states: Vec<(String, &'static str)>,
}

impl Round {
    /// The watch set taken now; a folder that went in between is skipped.
    pub(super) fn new(set: Targets) -> io::Result<Round> {
        // SAFETY: a plain syscall; the descriptor is owned right after.
        let raw = unsafe { libc::inotify_init1(libc::IN_CLOEXEC | libc::IN_NONBLOCK) };
        if raw < 0 {
            return Err(io::Error::last_os_error());
        }
        // SAFETY: `raw` is a fresh descriptor nobody else owns.
        let inotify = unsafe { OwnedFd::from_raw_fd(raw) };
        let mut only = HashMap::new();
        for target in set.dirs {
            if let Some(wd) = add(&inotify, &target.dir) {
                merge(&mut only, wd, target.only);
            }
        }
        let mounts = if set.mounts { File::open("/proc/self/mountinfo").ok() } else { None };
        Ok(Round { inotify, only, mounts, states: set.states })
    }

    /// Waits up to `timeout` (None: forever); what woke it is read off, so
    /// the next wait blocks again.
    pub(super) fn wait(&mut self, stop: &OwnedFd, timeout: Option<Duration>) -> io::Result<Woke> {
        let mut fds = vec![
            libc::pollfd { fd: stop.as_raw_fd(), events: libc::POLLIN, revents: 0 },
            libc::pollfd { fd: self.inotify.as_raw_fd(), events: libc::POLLIN, revents: 0 },
        ];
        if let Some(mounts) = &self.mounts {
            fds.push(libc::pollfd { fd: mounts.as_raw_fd(), events: libc::POLLPRI, revents: 0 });
        }
        let ms = timeout.map_or(-1, |t| i32::try_from(t.as_millis()).unwrap_or(i32::MAX));
        // SAFETY: `fds` is valid for its length.
        let n = unsafe { libc::poll(fds.as_mut_ptr(), fds.len() as libc::nfds_t, ms) };
        if n < 0 {
            let error = io::Error::last_os_error();
            let woke = Woke::Change { files: false, mounts: false };
            return if error.kind() == io::ErrorKind::Interrupted { Ok(woke) } else { Err(error) };
        }
        if n == 0 {
            return Ok(Woke::Timeout);
        }
        if fds[0].revents != 0 {
            return Ok(Woke::Stop);
        }
        let files = fds[1].revents != 0 && self.drain();
        let mounts = fds.get(2).is_some_and(|fd| fd.revents != 0);
        // The mount table stays signalled until read again from the start.
        if mounts && let Some(table) = self.mounts.as_mut() {
            let _ = table.seek(SeekFrom::Start(0)).and_then(|_| io::copy(table, &mut io::sink()));
        }
        Ok(Woke::Change { files, mounts })
    }
}

/// Adds `names` to watch `wd`'s: two paths to one folder (a symlinked
/// library, a missing folder's ancestor that is also watched) share one
/// `wd`, and each one's names count. Empty means any name, which wins.
pub(super) fn merge(only: &mut HashMap<i32, Vec<String>>, wd: i32, names: Vec<String>) {
    match only.get_mut(&wd) {
        None => {
            only.insert(wd, names);
        }
        Some(have) if have.is_empty() => {}
        Some(have) if names.is_empty() => have.clear(),
        Some(have) => {
            for name in names {
                if !have.contains(&name) {
                    have.push(name);
                }
            }
        }
    }
}

fn add(inotify: &OwnedFd, dir: &Path) -> Option<i32> {
    let c = CString::new(dir.as_os_str().as_bytes()).ok()?;
    // SAFETY: a valid fd and NUL-terminated path; a failure only skips it.
    let wd = unsafe { libc::inotify_add_watch(inotify.as_raw_fd(), c.as_ptr(), MASK) };
    (wd >= 0).then_some(wd)
}
