//! The Drive listing cache (PROTOCOL.md, "Google Drive", "Listing
//! cache"): a kept copy answers `list` at once and is read again in the
//! background, with `dirChanged` when it differs; the subfolders of a
//! listing are read ahead (both two at a time, prefetch.rs); writes drop
//! the copies of the folders they touch; the copies live in
//! `$XDG_CACHE_HOME/isla/drive`.

mod drops;
#[cfg(test)]
mod pool_tests;
mod prefetch;
mod store;
#[cfg(test)]
mod tests;

use std::collections::HashSet;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, LazyLock, Mutex, MutexGuard};
use std::time::Duration;

use serde_json::json;

use super::super::config;
use super::super::path::DrivePath;
use super::super::rclone::Failure;
use super::list::{self, Item};
use crate::fs::sys::lock;
use store::{Forget, Kept, Store};

use drops::backup_drop;

pub use drops::{copied, keep_accounts, made_in, run_ended};

/// The folders kept per remote.
const CAP: usize = 2000;
/// Changes reach the file at most this often.
const SAVE_AFTER: Duration = Duration::from_secs(5);
/// A copy younger than this (seconds) is not read again on an answer: it
/// was just read (the island lists again after `dirChanged`).
const RECHECK: i64 = 5;

/// Reads a folder.
pub type Read = dyn Fn(&DrivePath) -> Result<Vec<Item>, Failure> + Send + Sync;
/// A remote's drops of its backups' last runs.
pub type Ended = dyn Fn(&str) -> Vec<Forget> + Send + Sync;

/// What the cache does outside itself, so tests can stand in.
pub struct Hooks {
    /// Reads a folder (`rclone lsjson`).
    pub read: Box<Read>,
    /// A folder's listing changed (`dirChanged`).
    pub changed: Box<dyn Fn(&str) + Send + Sync>,
    /// The drops of a remote's backups' last runs, applied to copies
    /// read from its file.
    pub ended: Box<Ended>,
}

pub struct Cache {
    store: Mutex<Store>,
    hooks: Hooks,
    /// Folders being read in the background (`DrivePath` strings).
    busy: Mutex<HashSet<String>>,
    /// The folder a `list` asked for last.
    last: Mutex<Option<DrivePath>>,
    saving: AtomicBool,
    save_after: Duration,
    pool: prefetch::Pool,
}

/// A `list` answer: the items, and when they were read if kept.
pub struct Listed {
    pub items: Vec<Item>,
    pub cached: Option<i64>,
}

static GLOBAL: LazyLock<Arc<Cache>> = LazyLock::new(|| {
    let hooks = Hooks {
        read: Box::new(list::read),
        changed: Box::new(|path| crate::proto::event("dirChanged", json!({ "path": path }))),
        ended: Box::new(|remote| {
            let backups = config::load().backups;
            let ours = backups.iter().filter(|b| b.remote == remote);
            ours.map(|b| backup_drop(b, super::super::backup::finished(&b.id))).collect()
        }),
    };
    Arc::new(Cache::new(cache_dir(), SAVE_AFTER, hooks))
});

pub fn global() -> &'static Arc<Cache> {
    &GLOBAL
}

/// What the parent folder's kept copy says of `path`, reading nothing:
/// whether it is a folder, its size (0 when unknown) and mtime.
pub fn known(path: &DrivePath) -> Option<(bool, i64, i64)> {
    let parent = path.parent();
    let item = GLOBAL.store(&path.remote).item(&parent, path.name())?;
    Some((item.dir, item.size, item.mtime))
}

/// The kept copy of folder `dir`'s items, reading nothing.
pub fn kept(dir: &DrivePath) -> Option<Vec<Item>> {
    GLOBAL.store(&dir.remote).get(dir).map(|kept| kept.items)
}

fn cache_dir() -> PathBuf {
    std::env::var_os("XDG_CACHE_HOME")
        .map(PathBuf::from)
        .filter(|dir| dir.is_absolute())
        .unwrap_or_else(|| crate::entry::home().join(".cache"))
        .join("isla/drive")
}

pub fn now() -> i64 {
    chrono::Utc::now().timestamp()
}

/// Whether two listings differ in names, sizes, mtimes or folders.
pub fn differs(a: &[Item], b: &[Item]) -> bool {
    let keys = |items: &[Item]| {
        let mut keys: Vec<_> = items.iter().map(|i| (i.name.clone(), i.dir, i.size, i.mtime)).collect();
        keys.sort();
        keys
    };
    keys(a) != keys(b)
}

impl Cache {
    pub fn new(dir: PathBuf, save_after: Duration, hooks: Hooks) -> Cache {
        Cache {
            store: Mutex::new(Store::new(dir, CAP)),
            hooks,
            busy: Mutex::default(),
            last: Mutex::default(),
            saving: AtomicBool::new(false),
            save_after,
            pool: prefetch::Pool::default(),
        }
    }

    /// The store, with `remote` read from its file and its backups' runs
    /// that ended since applied.
    fn store(&self, remote: &str) -> MutexGuard<'_, Store> {
        let mut store = lock(&self.store);
        if !store.loaded(remote) {
            store.load(remote);
            (self.hooks.ended)(remote).into_iter().for_each(|drop| store.drop_copies(drop));
        }
        store
    }

    /// The folder's kept copy (read again in the background), else read
    /// now and kept.
    pub fn list(self: &Arc<Self>, dir: &DrivePath) -> Result<Listed, Failure> {
        *lock(&self.last) = Some(dir.clone());
        let kept = self.store(&dir.remote).get(dir);
        if let Some(Kept { read, items, .. }) = kept {
            if now() - read >= RECHECK {
                self.refresh(dir, items.clone());
            }
            return Ok(Listed { items, cached: Some(read) });
        }
        let seen = self.store(&dir.remote).dropped();
        let read = now();
        let items = (self.hooks.read)(dir)?;
        self.keep(dir, items.clone(), read, seen);
        self.prefetch_if_last(dir, &items);
        Ok(Listed { items, cached: None })
    }

    /// Reads and keeps the folder; its items and the copy they replaced,
    /// or `None` when the read failed (the copy stays).
    fn read_again(self: &Arc<Self>, dir: &DrivePath) -> Option<(Vec<Item>, Option<Kept>)> {
        let seen = self.store(&dir.remote).dropped();
        let read = now();
        let items = (self.hooks.read)(dir).ok()?;
        let old = self.keep(dir, items.clone(), read, seen).flatten();
        Some((items, old))
    }

    fn keep(
        self: &Arc<Self>,
        dir: &DrivePath,
        items: Vec<Item>,
        read: i64,
        seen: u64,
    ) -> Option<Option<Kept>> {
        let put = self.store(&dir.remote).put(dir, items, read, seen);
        if put.is_some() {
            self.save_soon();
        }
        put
    }

    /// Marks the folder as read in the background; false when it is.
    fn claim(&self, dir: &DrivePath) -> bool {
        lock(&self.busy).insert(dir.to_string())
    }

    fn release(&self, dir: &DrivePath) {
        lock(&self.busy).remove(&dir.to_string());
    }

    /// Writes the changed files once `save_after` passed.
    fn save_soon(self: &Arc<Self>) {
        if self.saving.swap(true, Ordering::SeqCst) {
            return;
        }
        let cache = Arc::clone(self);
        std::thread::spawn(move || {
            std::thread::sleep(cache.save_after);
            cache.flush();
        });
    }

    /// Writes the files of the remotes changed since the last write.
    pub fn flush(&self) {
        self.saving.store(false, Ordering::SeqCst);
        let files = lock(&self.store).take_dirty();
        for (file, bytes) in files {
            let _ = crate::fs::recents::write_atomic(&file, &bytes, 0o600);
        }
    }

    /// Removes the copies `drop` hits.
    pub fn drop_copies(self: &Arc<Self>, drop: Forget) {
        let remote = drop.remote.clone();
        self.store(&remote).drop_copies(drop);
        self.save_soon();
    }

    /// Forgets the remotes not in `accounts`, and their files.
    pub fn keep_accounts(&self, accounts: &[String]) {
        lock(&self.store).keep_only(accounts);
    }
}
