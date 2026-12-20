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
}

mod upkeep;

mod access;
pub use access::*;
