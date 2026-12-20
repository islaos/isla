//! The thumbnail queue and cache the web areas share: a FIFO served by up
//! to four workers that exist only while it holds work, `<id>.<ext>` files
//! with an LRU by mtime, and the eviction that keeps a cache under its cap.

use std::collections::{HashMap, VecDeque};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::time::SystemTime;

use serde_json::json;

use super::curl::Fail;
use crate::proto::Req;

mod evict;

pub use evict::evict;

const WORKERS: usize = 4;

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
