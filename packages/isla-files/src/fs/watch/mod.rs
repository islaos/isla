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

mod watched;
pub use watched::*;
