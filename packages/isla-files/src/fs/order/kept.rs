//! The listings `sort` can reorder: a few kept, the least recently used dropped first, ids unique across core restarts.

use std::collections::VecDeque;
use std::sync::Arc;
use std::time::{SystemTime, UNIX_EPOCH};

/// Kept listings by id. An id is this process's epoch and a count, so one
/// a view still holds from a core that restarted never names a listing of
/// the new core.
pub struct Kept<T> {
    epoch: String,
    next: u64,
    cap: usize,
    items: VecDeque<(String, Arc<T>)>,
}

impl<T> Kept<T> {
    pub fn new(epoch: String, cap: usize) -> Kept<T> {
        Kept { epoch, next: 1, cap, items: VecDeque::new() }
    }

    /// Keeps `rows` and returns their id. `replaces`, the requester's
    /// previous listing, goes first; then, when full, the least recently
    /// used.
    pub fn add(&mut self, rows: T, replaces: Option<&str>) -> String {
        if let Some(old) = replaces {
            self.items.retain(|(id, _)| id != old);
        }
        if self.items.len() >= self.cap {
            self.items.pop_front();
        }
        let id = format!("{}-{}", self.epoch, self.next);
        self.next += 1;
        self.items.push_back((id.clone(), Arc::new(rows)));
        id
    }

    /// The listing `id`, now the most recently used; `None` once dropped.
    pub fn get(&mut self, id: &str) -> Option<Arc<T>> {
        let at = self.items.iter().position(|(kept, _)| kept == id)?;
        let item = self.items.remove(at)?;
        let rows = Arc::clone(&item.1);
        self.items.push_back(item);
        Some(rows)
    }
}

/// This process's epoch: its start time in nanoseconds and its pid, in hex.
pub fn epoch() -> String {
    let nanos = SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_nanos());
    format!("{nanos:x}{:x}", std::process::id())
}
