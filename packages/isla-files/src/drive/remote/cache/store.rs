//! The kept listings: per remote, the folders read last (at most `cap`,
//! the least used go first), loaded from and saved to
//! `lists-<remote>.json`, and the drops (invalidations) of copies.

use std::collections::{HashMap, VecDeque};
use std::path::{Path, PathBuf};

use serde::{Deserialize, Serialize};

use super::super::super::path::DrivePath;
use super::super::list::Item;

/// The drops remembered for reads in flight; an older read is dropped.
const DROP_LOG: usize = 64;

/// A folder's listing as kept: when it was read (unix time), when it was
/// last used (a counter), and its items.
#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
pub struct Kept {
    pub read: i64,
    pub used: u64,
    pub items: Vec<Item>,
}

/// One remote's file: its folders by path inside the remote.
#[derive(Serialize, Deserialize, Default)]
struct Remote {
    folders: HashMap<String, Kept>,
    #[serde(skip)]
    dirty: bool,
}

/// What a drop removes: the copies of `folders`, of every folder in
/// `trees` (them included), read at or before `before`.
#[derive(Clone, Debug)]
pub struct Forget {
    pub remote: String,
    pub trees: Vec<String>,
    pub folders: Vec<String>,
    pub before: i64,
}

impl Forget {
    pub fn hits(&self, remote: &str, path: &str, read: i64) -> bool {
        remote == self.remote
            && read <= self.before
            && (self.folders.iter().any(|f| f == path)
                || self.trees.iter().any(|t| t.is_empty() || path == t || path.starts_with(&format!("{t}/"))))
    }
}

pub struct Store {
    dir: PathBuf,
    cap: usize,
    clock: u64,
    remotes: HashMap<String, Remote>,
    /// The last drops (at most `DROP_LOG`), newest last, by number.
    drops: VecDeque<(u64, Forget)>,
    dropped: u64,
}

impl Store {
    pub fn new(dir: PathBuf, cap: usize) -> Store {
        Store { dir, cap, clock: 0, remotes: HashMap::new(), drops: VecDeque::new(), dropped: 0 }
    }

    pub fn file(dir: &Path, remote: &str) -> PathBuf {
        dir.join(format!("lists-{remote}.json"))
    }

    /// Whether the remote's file was read already.
    pub fn loaded(&self, remote: &str) -> bool {
        self.remotes.contains_key(remote)
    }

    /// Reads the remote's file, unless read already.
    pub fn load(&mut self, remote: &str) {
        self.remote(remote);
    }

    /// The remote, read from its file the first time (a damaged or
    /// missing file reads as empty).
    fn remote(&mut self, remote: &str) -> &mut Remote {
        if !self.remotes.contains_key(remote) {
            let loaded: Remote = std::fs::read(Store::file(&self.dir, remote))
                .ok()
                .and_then(|bytes| serde_json::from_slice(&bytes).ok())
                .unwrap_or_default();
            let used = loaded.folders.values().map(|kept| kept.used).max().unwrap_or(0);
            self.clock = self.clock.max(used);
            self.remotes.insert(remote.to_owned(), loaded);
        }
        self.remotes.get_mut(remote).expect("inserted")
    }

    /// The folder's copy, now the last used.
    pub fn get(&mut self, dir: &DrivePath) -> Option<Kept> {
        self.clock += 1;
        let clock = self.clock;
        let remote = self.remote(&dir.remote);
        let kept = remote.folders.get_mut(&dir.path)?;
        kept.used = clock;
        // The new use order is saved with the next change.
        Some(kept.clone())
    }

    /// The item `name` in the folder's copy, if kept (the use order stays).
    pub fn item(&mut self, dir: &DrivePath, name: &str) -> Option<Item> {
        self.remote(&dir.remote).folders.get(&dir.path)?.items.iter().find(|item| item.name == name).cloned()
    }

    /// Whether the folder has a copy read at or after `since`.
    pub fn fresh(&mut self, dir: &DrivePath, since: i64) -> bool {
        self.remote(&dir.remote).folders.get(&dir.path).is_some_and(|kept| kept.read >= since)
    }

    /// The number of the last drop, to see drops during a read.
    pub fn dropped(&self) -> u64 {
        self.dropped
    }

    /// Keeps a listing read at `read`, unless a drop since drop number
    /// `seen` hit it (the read may predate the change); returns the copy
    /// it replaced.
    pub fn put(&mut self, dir: &DrivePath, items: Vec<Item>, read: i64, seen: u64) -> Option<Option<Kept>> {
        let missed = self.drops.front().is_some_and(|(n, _)| *n > seen + 1) && self.dropped > seen;
        let hit = self.drops.iter().any(|(n, drop)| *n > seen && drop.hits(&dir.remote, &dir.path, read));
        if missed || hit {
            return None;
        }
        self.clock += 1;
        let (cap, used) = (self.cap, self.clock);
        let remote = self.remote(&dir.remote);
        let old = remote.folders.insert(dir.path.clone(), Kept { read, used, items });
        remote.dirty = true;
        while remote.folders.len() > cap {
            let Some(oldest) =
                remote.folders.iter().min_by_key(|(_, kept)| kept.used).map(|(p, _)| p.clone())
            else {
                break;
            };
            remote.folders.remove(&oldest);
        }
        Some(old)
    }

    /// Removes the copies the drop hits, and remembers it for reads in
    /// flight.
    pub fn drop_copies(&mut self, drop: Forget) {
        let remote = self.remote(&drop.remote);
        let before = remote.folders.len();
        remote.folders.retain(|path, kept| !drop.hits(&drop.remote, path, kept.read));
        remote.dirty |= remote.folders.len() != before;
        self.dropped += 1;
        self.drops.push_back((self.dropped, drop));
        if self.drops.len() > DROP_LOG {
            self.drops.pop_front();
        }
    }

    /// Forgets every remote not in `accounts`, and removes its file.
    pub fn keep_only(&mut self, accounts: &[String]) {
        self.remotes.retain(|remote, _| accounts.contains(remote));
        let Ok(files) = std::fs::read_dir(&self.dir) else { return };
        for file in files.flatten() {
            let name = file.file_name().to_string_lossy().into_owned();
            let remote = name.strip_prefix("lists-").and_then(|rest| rest.strip_suffix(".json"));
            if remote.is_some_and(|remote| !accounts.iter().any(|a| a == remote)) {
                let _ = std::fs::remove_file(file.path());
            }
        }
    }

    /// The files of the remotes changed since the last save, with their
    /// contents; they count as saved.
    pub fn take_dirty(&mut self) -> Vec<(PathBuf, Vec<u8>)> {
        let dir = self.dir.clone();
        self.remotes
            .iter_mut()
            .filter(|(_, remote)| remote.dirty)
            .filter_map(|(name, remote)| {
                remote.dirty = false;
                Some((Store::file(&dir, name), serde_json::to_vec(&*remote).ok()?))
            })
            .collect()
    }
}
