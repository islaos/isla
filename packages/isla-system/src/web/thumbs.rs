//! The thumbnail queue and cache the web areas share: a FIFO served by up
//! to four workers that exist only while it holds work, `<id>.<ext>` files
//! with an LRU by mtime, and the eviction that keeps a cache under its cap.

use std::collections::{HashMap, VecDeque};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::time::{Duration, SystemTime};

use serde_json::json;

use super::curl::Fail;
use crate::proto::Req;

const WORKERS: usize = 4;
/// Past HIGH bytes the oldest thumbs go until LOW is left.
const HIGH: u64 = 64 * 1024 * 1024;
const LOW: u64 = 48 * 1024 * 1024;
/// A `.part` this old belongs to nobody.
const STALE: Duration = Duration::from_secs(3600);

/// An area with thumbnails: its queue, its cache and its fetch.
pub trait Source: Send + Sync + 'static {
    fn queue(&self) -> &Mutex<Queue>;
    fn cache(&self) -> Option<&Path>;
    /// Fetches and checks `id`'s thumb into the cache: its path.
    fn fetch(&self, id: &str) -> Result<PathBuf, Fail>;
    /// Sends a failure, logged.
    fn reject(&self, req: Req, error: &Fail);
}

#[derive(Default)]
pub struct Queue {
    /// Ids waiting for a worker, oldest first.
    pending: VecDeque<String>,
    /// Requests per id queued or running: all answered by one fetch.
    waiters: HashMap<String, Vec<Req>>,
    workers: usize,
}

fn lock<S: Source>(source: &S) -> std::sync::MutexGuard<'_, Queue> {
    source.queue().lock().unwrap_or_else(|e| e.into_inner())
}

/// The cached thumb of `id` (any of `exts`), its mtime bumped.
pub fn hit(dir: &Path, id: &str, exts: &[&str]) -> Option<PathBuf> {
    let path = exts.iter().map(|ext| dir.join(format!("{id}.{ext}"))).find(|path| path.is_file())?;
    if let Ok(file) = std::fs::File::options().write(true).open(&path) {
        let _ = file.set_modified(SystemTime::now());
    }
    Some(path)
}

/// Queues `id` (or joins the fetch already queued or running for it) and
/// spawns a worker when fewer than four run.
pub fn request<S: Source>(source: &Arc<S>, id: String, req: Req) {
    let mut queue = lock(source.as_ref());
    if let Some(waiters) = queue.waiters.get_mut(&id) {
        waiters.push(req);
        return;
    }
    queue.waiters.insert(id.clone(), vec![req]);
    queue.pending.push_back(id);
    if queue.workers < WORKERS {
        queue.workers += 1;
        let source = source.clone();
        std::thread::spawn(move || work(source.as_ref()));
    }
}

/// Fails the queued (not running) thumbs with `cancelled`: every one, or
/// only `only`'s (a tile scrolled away before its thumb was fetched).
pub fn cancel<S: Source>(source: &S, only: Option<&str>) {
    let dropped: Vec<Req> = {
        let mut queue = lock(source);
        let mut ids = Vec::new();
        queue.pending.retain(|id| {
            let drop = only.is_none_or(|only| only == id);
            if drop {
                ids.push(id.clone());
            }
            !drop
        });
        ids.iter().filter_map(|id| queue.waiters.remove(id)).flatten().collect()
    };
    for req in dropped {
        req.fail("cancelled", "cancelled");
    }
}

/// A worker: fetches until the queue is empty, then exits; the last one
/// out runs the eviction.
fn work<S: Source>(source: &S) {
    loop {
        let next = {
            let mut queue = lock(source);
            let next = queue.pending.pop_front();
            if next.is_none() {
                queue.workers -= 1;
            }
            next.ok_or(queue.workers == 0)
        };
        let id = match next {
            Ok(id) => id,
            Err(last) => {
                if let (true, Some(dir)) = (last, source.cache()) {
                    evict(dir);
                }
                return;
            }
        };
        let result = source.fetch(&id);
        let waiters = lock(source).waiters.remove(&id);
        for req in waiters.into_iter().flatten() {
            match &result {
                Ok(path) => req.ok(json!({ "path": path })),
                Err(error) => source.reject(req, error),
            }
        }
    }
}

/// Deletes stale `.part` files, then the oldest thumbs while the cache is
/// over its cap.
pub fn evict(dir: &Path) {
    let Ok(entries) = std::fs::read_dir(dir) else { return };
    let now = SystemTime::now();
    let mut files = Vec::new();
    for entry in entries.flatten() {
        let Ok(meta) = entry.metadata() else { continue };
        if !meta.is_file() {
            continue;
        }
        let modified = meta.modified().unwrap_or(now);
        let path = entry.path();
        if path.extension().is_some_and(|ext| ext == "part") {
            if now.duration_since(modified).is_ok_and(|age| age > STALE) {
                let _ = std::fs::remove_file(&path);
            }
            continue;
        }
        files.push((path, meta.len(), modified));
    }
    for path in victims(files, HIGH, LOW) {
        let _ = std::fs::remove_file(path);
    }
}

/// The files to delete, oldest first: none while the total is at most
/// `high`, else until at most `low` is left.
fn victims(mut files: Vec<(PathBuf, u64, SystemTime)>, high: u64, low: u64) -> Vec<PathBuf> {
    let mut total: u64 = files.iter().map(|(_, size, _)| size).sum();
    if total <= high {
        return Vec::new();
    }
    files.sort_by_key(|(_, _, modified)| *modified);
    let mut out = Vec::new();
    for (path, size, _) in files {
        if total <= low {
            break;
        }
        total -= size;
        out.push(path);
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn file(name: &str, size: u64, age: u64) -> (PathBuf, u64, SystemTime) {
        (PathBuf::from(name), size, SystemTime::UNIX_EPOCH + Duration::from_secs(1000 - age))
    }

    #[test]
    fn under_the_cap_nothing_goes() {
        let files = vec![file("a", 30, 5), file("b", 34, 1)];
        assert!(victims(files, 64, 48).is_empty());
    }

    #[test]
    fn over_the_cap_the_oldest_go_down_to_the_low_mark() {
        let files = vec![file("new", 20, 1), file("old", 20, 30), file("mid", 20, 10), file("older", 10, 40)];
        let gone: Vec<String> = victims(files, 64, 48).iter().map(|p| p.display().to_string()).collect();
        assert_eq!(gone, ["older", "old"], "70 -> 60 -> 40");
    }
}
