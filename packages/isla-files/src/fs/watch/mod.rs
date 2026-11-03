//! Change events: `dirChanged` for the watched directories and the trash
//! (inotify, straight through libc so no `notify` backend feature is
//! needed), `placesChanged` when mounts, udisks2 drives or the GTK
//! bookmarks change, `driveBackupsChanged` when Drive's backups config or
//! a run's state file changes.

mod event_loop;
mod inotify;

use std::collections::HashMap;
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::DirBuilderExt;
use std::path::{Path, PathBuf};
use std::sync::{Mutex, OnceLock};
use std::time::Instant;

use serde_json::json;

use super::sys::lock;
use super::trash;

const TRASH: &str = "trash:";
/// The label of the directories the GTK bookmarks file lives in, which
/// report through the places rather than `dirChanged`.
const BOOKMARKS: &str = "bookmarks:";
/// The labels of Drive's config directory and its run state directory,
/// which report as `driveBackupsChanged`.
const DRIVE_CONFIG: &str = "driveConfig:";
const DRIVE_STATE: &str = "driveState:";

/// Labels with changes not reported yet: when the first and the last came.
type Pending = HashMap<String, (Instant, Instant)>;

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
    /// Descriptors of the bookmarks file's directory (or the config
    /// directory until that exists) and of a symlinked file's target's.
    bookmarks: Vec<i32>,
    /// The names in those directories that concern the bookmarks.
    bookmark_names: Vec<Vec<u8>>,
    /// Descriptors of Drive's config and state directories.
    drive: Vec<i32>,
    places_dirty: Option<Instant>,
    /// The last change to Drive's backups not reported yet.
    drive_dirty: Option<Instant>,
}

static WATCHER: OnceLock<Watcher> = OnceLock::new();

impl Watcher {
    fn attach(&self, state: &mut State, path: &Path, label: &str) -> Option<i32> {
        let wd = inotify::add_watch(self.fd.as_raw_fd(), path)?;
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

    /// Marks the places as changed, for the loop to report once settled.
    fn mark_places(&self) {
        lock(&self.state).places_dirty.get_or_insert_with(Instant::now);
    }

    fn poke(&self) {
        let one: u64 = 1;
        // SAFETY: writes 8 bytes from a live u64 to our eventfd.
        unsafe { libc::write(self.wake.as_raw_fd(), (&one as *const u64).cast(), 8) };
    }
}

/// Replaces the set of watched directories; Drive paths are ignored.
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
        if state.user.contains_key(path) || crate::drive::is_drive(path) {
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

/// The directories to watch for the GTK bookmarks, and the names in them
/// that concern it: the file's directory, or the config directory until
/// that exists, plus the target's directory when the file is a symlink
/// (a dotfiles manager's).
fn bookmark_watch() -> (Vec<PathBuf>, Vec<Vec<u8>>) {
    let file = super::places::bookmarks_file();
    let dir = file.parent().map(Path::to_path_buf).unwrap_or_default();
    let mut dirs = vec![if dir.is_dir() { dir.clone() } else { super::sys::config_home() }];
    let mut names = vec![b"bookmarks".to_vec(), b"gtk-3.0".to_vec()];
    if let Ok(real) = std::fs::canonicalize(&file)
        && let (Some(parent), Some(name)) = (real.parent(), real.file_name())
        && std::fs::canonicalize(&dir).ok().as_deref() != Some(parent)
    {
        dirs.push(parent.to_path_buf());
        names.push(name.as_bytes().to_vec());
    }
    (dirs, names)
}

/// Watches the directories of the GTK bookmarks (`bookmark_watch`), so
/// edits from other apps update the places. Adds the watches again each
/// time: a directory swapped for another gets a new descriptor, and the
/// old one goes.
fn refresh_bookmarks() {
    let Some(watcher) = WATCHER.get() else { return };
    let (dirs, names) = bookmark_watch();
    let mut state = lock(&watcher.state);
    let fresh: Vec<i32> = dirs.iter().filter_map(|dir| watcher.attach(&mut state, dir, BOOKMARKS)).collect();
    for wd in std::mem::take(&mut state.bookmarks) {
        if !fresh.contains(&wd) {
            watcher.detach(&mut state, wd, BOOKMARKS);
        }
    }
    state.bookmarks = fresh;
    state.bookmark_names = names;
}

/// Watches Drive's config directory and its run state directory, made
/// first so their first files are seen; again after each report, as for
/// the bookmarks.
fn refresh_drive() {
    let Some(watcher) = WATCHER.get() else { return };
    let (config, state_dir) = crate::drive::watch_dirs();
    let mut state = lock(&watcher.state);
    let mut fresh = Vec::new();
    for (dir, label) in [(config, DRIVE_CONFIG), (state_dir, DRIVE_STATE)] {
        let _ = std::fs::DirBuilder::new().recursive(true).mode(0o700).create(&dir);
        fresh.extend(watcher.attach(&mut state, &dir, label));
    }
    for wd in std::mem::take(&mut state.drive) {
        if !fresh.contains(&wd) {
            watcher.detach(&mut state, wd, DRIVE_CONFIG);
            watcher.detach(&mut state, wd, DRIVE_STATE);
        }
    }
    state.drive = fresh;
}

/// Marks the places as changed; the loop reports it once things settle.
pub fn places_changed() {
    let Some(watcher) = WATCHER.get() else { return };
    watcher.mark_places();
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
    refresh_bookmarks();
    refresh_drive();
    std::thread::spawn(event_loop::run);
    std::thread::spawn(super::places::watch_udisks);
}
