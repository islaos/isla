//! `workshopWatch`: while the island shows the Workshop, inotify on the
//! libraries' watch set (library::targets: each folder with the names in
//! it that count) and, when a library holds Wallpaper Engine, POLLPRI on
//! /proc/self/mountinfo. A settled burst sends one `workshopChanged`: any
//! inotify change that counts, or a mount change that moved a Wallpaper
//! Engine library's state (Docker's overlay churn moves none, so says
//! nothing). A blocking poll: nothing runs between changes; stopping never
//! waits for the thread, which ends at its next look at the stop pipe.

use std::collections::HashMap;
use std::ffi::{CString, OsStr};
use std::fs::File;
use std::io::{self, Seek, SeekFrom};
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::ffi::OsStrExt;
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

use serde_json::json;

use super::library::targets::{self, Targets};
use crate::camera::watch::events;
use crate::proto;

/// A burst (Steam writing an item: folders, then files, then a rename) is
/// one listing once it has been quiet this long.
const SETTLE: Duration = Duration::from_millis(800);
/// A burst that never goes quiet (a long download) is reported anyway.
const SETTLE_MAX: Duration = Duration::from_secs(5);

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

/// What one wait saw.
#[derive(Debug, PartialEq)]
enum Woke {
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
struct Round {
    inotify: OwnedFd,
    only: HashMap<i32, Vec<String>>,
    mounts: Option<File>,
    states: Vec<(String, &'static str)>,
}

impl Round {
    /// The watch set taken now; a folder that went in between is skipped.
    fn new(set: Targets) -> io::Result<Round> {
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
    fn wait(&mut self, stop: &OwnedFd, timeout: Option<Duration>) -> io::Result<Woke> {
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

    /// Reads off every queued event; true when one counts: on a watch
    /// itself (deleted, moved, unmounted), or on a name its target takes.
    fn drain(&self) -> bool {
        let mut counts = false;
        let mut buf = [0u64; 512];
        loop {
            // SAFETY: the buffer is valid for its whole byte length.
            let n = unsafe {
                libc::read(self.inotify.as_raw_fd(), buf.as_mut_ptr().cast(), std::mem::size_of_val(&buf))
            };
            if n <= 0 {
                return counts;
            }
            // SAFETY: u64 has no padding, and u8 has no alignment needs.
            let bytes = unsafe { std::slice::from_raw_parts(buf.as_ptr().cast::<u8>(), n.unsigned_abs()) };
            for (wd, mask, name) in events(bytes) {
                counts |= self.counts(wd, mask, name);
            }
        }
    }

    fn counts(&self, wd: i32, mask: u32, name: &[u8]) -> bool {
        let itself = libc::IN_DELETE_SELF | libc::IN_MOVE_SELF | libc::IN_UNMOUNT | libc::IN_Q_OVERFLOW;
        if mask & itself != 0 || name.is_empty() {
            return true;
        }
        let name = OsStr::from_bytes(name).to_string_lossy();
        self.only.get(&wd).is_none_or(|only| only.is_empty() || only.iter().any(|n| *n == name))
    }
}

/// Adds `names` to watch `wd`'s: two paths to one folder (a symlinked
/// library, a missing folder's ancestor that is also watched) share one
/// `wd`, and each one's names count. Empty means any name, which wins.
fn merge(only: &mut HashMap<i32, Vec<String>>, wd: i32, names: Vec<String>) {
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

#[cfg(test)]
mod tests {
    use super::{Round, Woke, pipe};
    use crate::workshop::library::targets::{Target, Targets};
    use std::collections::HashMap;
    use std::time::Duration;

    fn set(dir: &std::path::Path, only: &[&str]) -> Targets {
        let only = only.iter().map(|n| n.to_string()).collect();
        Targets { dirs: vec![Target { dir: dir.to_path_buf(), only }], mounts: false, states: Vec::new() }
    }

    #[test]
    fn one_folder_twice_counts_the_names_of_both() {
        let names = |n: &[&str]| n.iter().map(|s| s.to_string()).collect::<Vec<_>>();
        let mut only = HashMap::new();
        super::merge(&mut only, 1, names(&["libraryfolders.vdf"]));
        super::merge(&mut only, 1, names(&["workshop", "libraryfolders.vdf"]));
        assert_eq!(only[&1], names(&["libraryfolders.vdf", "workshop"]), "union, once each");
        super::merge(&mut only, 1, Vec::new());
        assert!(only[&1].is_empty(), "any name wins");
        super::merge(&mut only, 1, names(&["workshop"]));
        assert!(only[&1].is_empty(), "still any name");
        super::merge(&mut only, 2, Vec::new());
        super::merge(&mut only, 2, names(&["workshop"]));
        assert!(only[&2].is_empty(), "any name first, then a name");
    }

    #[test]
    fn only_the_names_that_count_wake_it_and_stop_ends_it() {
        let dir = std::env::temp_dir().join(format!("isla-workshop-watch-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let (stop_read, stop_write) = pipe().unwrap();
        let mut round = Round::new(set(&dir, &["libraryfolders.vdf", "workshop"])).unwrap();
        let short = Some(Duration::from_millis(50));
        let quiet = |round: &mut Round| round.wait(&stop_read, short).unwrap();
        assert_eq!(quiet(&mut round), Woke::Timeout, "nothing happened");
        std::fs::write(dir.join("appmanifest_730.acf"), b"x").unwrap();
        assert_eq!(
            quiet(&mut round),
            Woke::Change { files: false, mounts: false },
            "another game's manifest"
        );
        std::fs::create_dir(dir.join("workshop")).unwrap();
        assert_eq!(quiet(&mut round), Woke::Change { files: true, mounts: false }, "the workshop folder");
        assert_eq!(quiet(&mut round), Woke::Timeout, "read off: quiet again");
        std::fs::write(dir.join("libraryfolders.vdf"), b"x").unwrap();
        assert_eq!(quiet(&mut round), Woke::Change { files: true, mounts: false }, "the vdf");
        super::Watcher { stop: stop_write }.stop();
        assert_eq!(round.wait(&stop_read, None).unwrap(), Woke::Stop, "told to stop");
        assert!(super::stopped(&stop_read));
        std::fs::remove_dir_all(&dir).unwrap();
    }
}
