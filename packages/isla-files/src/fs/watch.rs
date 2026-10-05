//! Change events: `dirChanged` for the watched directories and the trash
//! (inotify, straight through libc so no `notify` backend feature is
//! needed), `placesChanged` when mounts or udisks2 drives change.

use std::collections::HashMap;
use std::ffi::CString;
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::DirBuilderExt;
use std::path::{Path, PathBuf};
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};

use serde_json::json;

use super::sys::lock;
use super::trash;

/// Quiet time before a burst of changes is reported.
const DEBOUNCE: Duration = Duration::from_millis(150);
/// A directory that never goes quiet (a long copy) still reports this often.
const MAX_DELAY: Duration = Duration::from_millis(1000);
const PLACES_DEBOUNCE: Duration = Duration::from_millis(300);
const TRASH: &str = "trash:";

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

struct Watcher {
    fd: OwnedFd,
    /// eventfd that wakes the loop for places changes from other threads.
    wake: OwnedFd,
    state: Mutex<State>,
}

#[derive(Default)]
struct State {
    /// Labels (a directory path, or `trash:`) each watch descriptor reports.
    labels: HashMap<i32, Vec<String>>,
    /// Directory paths the island asked for, with their descriptors.
    user: HashMap<String, i32>,
    /// Trash `files/` directories, with their descriptors.
    trash: HashMap<PathBuf, i32>,
    places_dirty: Option<Instant>,
}

static WATCHER: OnceLock<Watcher> = OnceLock::new();

fn add_watch(fd: i32, path: &Path) -> Option<i32> {
    let c = CString::new(path.as_os_str().as_bytes()).ok()?;
    // SAFETY: `fd` is our inotify descriptor and `c` a valid C string.
    let wd = unsafe { libc::inotify_add_watch(fd, c.as_ptr(), MASK) };
    (wd >= 0).then_some(wd)
}

impl Watcher {
    fn attach(&self, state: &mut State, path: &Path, label: &str) -> Option<i32> {
        let wd = add_watch(self.fd.as_raw_fd(), path)?;
        let labels = state.labels.entry(wd).or_default();
        if !labels.iter().any(|l| l == label) {
            labels.push(label.to_owned());
        }
        Some(wd)
    }

    fn detach(&self, state: &mut State, wd: i32, label: &str) {
        let Some(labels) = state.labels.get_mut(&wd) else { return };
        labels.retain(|l| l != label);
        if labels.is_empty() {
            state.labels.remove(&wd);
            // SAFETY: plain syscall on our descriptor; a stale wd only errors.
            unsafe { libc::inotify_rm_watch(self.fd.as_raw_fd(), wd) };
        }
    }

    fn poke(&self) {
        let one: u64 = 1;
        // SAFETY: writes 8 bytes from a live u64 to our eventfd.
        unsafe { libc::write(self.wake.as_raw_fd(), (&one as *const u64).cast(), 8) };
    }
}

/// Replaces the set of watched directories.
pub fn set(paths: &[String]) {
    let Some(watcher) = WATCHER.get() else { return };
    let mut state = lock(&watcher.state);
    let old: Vec<(String, i32)> = state.user.drain().collect();
    for (path, wd) in old {
        if !paths.contains(&path) {
            watcher.detach(&mut state, wd, &path);
        } else {
            state.user.insert(path, wd);
        }
    }
    for path in paths {
        if state.user.contains_key(path) {
            continue;
        }
        if let Some(wd) = watcher.attach(&mut state, Path::new(path), path) {
            state.user.insert(path.clone(), wd);
        }
    }
}

/// Re-reads which trash directories exist (after a trash job may have
/// made one, or a mount came or went). Returns whether a new one is now
/// watched: its first changes happened before the watch, so callers
/// report them.
pub fn refresh_trash() -> bool {
    let Some(watcher) = WATCHER.get() else { return false };
    let dirs = trash::watch_dirs();
    let mut state = lock(&watcher.state);
    let old: Vec<(PathBuf, i32)> = state.trash.drain().collect();
    for (dir, wd) in old {
        if dirs.contains(&dir) {
            state.trash.insert(dir, wd);
        } else {
            watcher.detach(&mut state, wd, TRASH);
        }
    }
    let mut added = false;
    for dir in dirs {
        if state.trash.contains_key(&dir) {
            continue;
        }
        if let Some(wd) = watcher.attach(&mut state, &dir, TRASH) {
            state.trash.insert(dir, wd);
            added = true;
        }
    }
    added
}

/// After a job that touched the trash: watch any trash it created, and
/// report the change if that watch came too late to see it.
pub fn trash_job_done() {
    if refresh_trash() {
        crate::proto::event("dirChanged", json!({ "path": TRASH }));
        places_changed();
    }
}

/// Marks the places as changed; the loop reports it once things settle.
pub fn places_changed() {
    let Some(watcher) = WATCHER.get() else { return };
    lock(&watcher.state).places_dirty.get_or_insert_with(Instant::now);
    watcher.poke();
}

/// Starts the watcher threads.
pub fn start() {
    // SAFETY: plain syscalls; results are checked before use.
    let fd = unsafe { libc::inotify_init1(libc::IN_NONBLOCK | libc::IN_CLOEXEC) };
    let wake = unsafe { libc::eventfd(0, libc::EFD_NONBLOCK | libc::EFD_CLOEXEC) };
    if fd < 0 || wake < 0 {
        eprintln!("isla-files: no inotify, directories will not refresh by themselves");
        return;
    }
    // SAFETY: both descriptors were just created and are owned here.
    let watcher = unsafe {
        Watcher { fd: OwnedFd::from_raw_fd(fd), wake: OwnedFd::from_raw_fd(wake), state: Mutex::default() }
    };
    if WATCHER.set(watcher).is_err() {
        return;
    }
    // The home trash always exists for us to watch, as GLib does.
    let _ = std::fs::DirBuilder::new().recursive(true).mode(0o700).create(trash::home_trash().join("files"));
    refresh_trash();
    std::thread::spawn(run);
    std::thread::spawn(super::places::watch_udisks);
}

fn run() {
    let watcher = WATCHER.get().expect("started");
    let mountinfo = std::fs::File::open("/proc/self/mountinfo").ok();
    let mut pending: HashMap<String, (Instant, Instant)> = HashMap::new();
    let mut buf = vec![0u8; 64 * 1024];
    loop {
        let now = Instant::now();
        let places_at = lock(&watcher.state).places_dirty.map(|t| t + PLACES_DEBOUNCE);
        let next = pending
            .values()
            .map(|(first, last)| (*last + DEBOUNCE).min(*first + MAX_DELAY))
            .chain(places_at)
            .min();
        let timeout = next.map_or(-1, |at| at.saturating_duration_since(now).as_millis().min(60_000) as i32);
        let mut fds = vec![
            libc::pollfd { fd: watcher.fd.as_raw_fd(), events: libc::POLLIN, revents: 0 },
            libc::pollfd { fd: watcher.wake.as_raw_fd(), events: libc::POLLIN, revents: 0 },
        ];
        if let Some(file) = &mountinfo {
            fds.push(libc::pollfd { fd: file.as_raw_fd(), events: libc::POLLPRI, revents: 0 });
        }
        // SAFETY: `fds` is a live array of pollfd of the given length.
        let n = unsafe { libc::poll(fds.as_mut_ptr(), fds.len() as libc::nfds_t, timeout) };
        if n < 0 && std::io::Error::last_os_error().raw_os_error() != Some(libc::EINTR) {
            std::thread::sleep(Duration::from_millis(100));
        }
        if fds[0].revents & libc::POLLIN != 0 {
            read_events(watcher, &mut buf, &mut pending);
        }
        if fds[1].revents & libc::POLLIN != 0 {
            let mut count = [0u8; 8];
            // SAFETY: reads 8 bytes into a live buffer from our eventfd.
            unsafe { libc::read(watcher.wake.as_raw_fd(), count.as_mut_ptr().cast(), 8) };
        }
        if fds.get(2).is_some_and(|f| f.revents & (libc::POLLPRI | libc::POLLERR) != 0) {
            // The kernel flags mountinfo until it is read again.
            if let Some(file) = &mountinfo {
                drain(file);
            }
            lock(&watcher.state).places_dirty.get_or_insert_with(Instant::now);
        }
        let now = Instant::now();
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
                lock(&watcher.state).places_dirty.get_or_insert_with(Instant::now);
            }
        }
        let places_due = {
            let mut state = lock(&watcher.state);
            match state.places_dirty {
                Some(at) if now >= at + PLACES_DEBOUNCE => {
                    state.places_dirty = None;
                    true
                }
                _ => false,
            }
        };
        if places_due {
            refresh_trash();
            crate::proto::event("placesChanged", json!({}));
        }
    }
}

fn drain(file: &std::fs::File) {
    use std::io::{Read, Seek};
    let mut file = file;
    let _ = file.seek(std::io::SeekFrom::Start(0));
    let mut sink = Vec::new();
    let _ = file.read_to_end(&mut sink);
}

fn read_events(watcher: &Watcher, buf: &mut [u8], pending: &mut HashMap<String, (Instant, Instant)>) {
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
            at += header + event.len as usize;
            if event.mask & libc::IN_Q_OVERFLOW != 0 {
                // Events were lost: everything may have changed.
                for labels in state.labels.values() {
                    for label in labels {
                        pending.entry(label.clone()).or_insert((now, now)).1 = now;
                    }
                }
                continue;
            }
            if event.mask & libc::IN_IGNORED != 0 {
                // The directory is gone; its watch went with it.
                if let Some(labels) = state.labels.remove(&event.wd) {
                    for label in labels {
                        pending.entry(label.clone()).or_insert((now, now)).1 = now;
                        state.user.retain(|_, wd| *wd != event.wd);
                        state.trash.retain(|_, wd| *wd != event.wd);
                    }
                }
                continue;
            }
            if let Some(labels) = state.labels.get(&event.wd) {
                for label in labels {
                    pending.entry(label.clone()).or_insert((now, now)).1 = now;
                }
            }
        }
    }
}
