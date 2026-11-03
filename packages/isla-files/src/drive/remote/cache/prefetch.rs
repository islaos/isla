//! The background reads, by two workers, so never more than two run at
//! once: refreshes of the copies a user's `list` answered come first (one
//! per folder, however often it is listed), then reading ahead, the
//! subfolders of a listing without a copy younger than 10 minutes, those
//! of a newer listing replacing those still waiting. A `list` without a
//! copy reads on its own thread, so it never waits behind them.

use std::collections::VecDeque;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Condvar, Mutex};

use super::super::super::path::DrivePath;
use super::super::list::Item;
use super::{Cache, RECHECK, differs, now};
use crate::fs::sys::lock;

/// Reads at once at most.
pub const WORKERS: usize = 2;
/// Copies older than this (seconds) are read again.
const STALE: i64 = 10 * 60;

#[derive(Default)]
pub struct Pool {
    pub(super) queue: Mutex<Queue>,
    wake: Condvar,
    started: AtomicBool,
}

/// The reads waiting.
#[derive(Default)]
pub(super) struct Queue {
    /// Folders a `list` answered from a copy, with the items it showed.
    refresh: VecDeque<(DrivePath, Vec<Item>)>,
    /// Subfolders to read ahead.
    ahead: VecDeque<DrivePath>,
}

impl Queue {
    #[cfg(test)]
    pub(super) fn is_empty(&self) -> bool {
        self.refresh.is_empty() && self.ahead.is_empty()
    }

    fn pop(&mut self) -> Option<Job> {
        let refresh = self.refresh.pop_front().map(|(dir, shown)| Job::Refresh(dir, shown));
        refresh.or_else(|| self.ahead.pop_front().map(Job::Ahead))
    }
}

enum Job {
    Refresh(DrivePath, Vec<Item>),
    Ahead(DrivePath),
}

impl Job {
    fn dir(&self) -> &DrivePath {
        match self {
            Job::Refresh(dir, _) | Job::Ahead(dir) => dir,
        }
    }
}

impl Cache {
    /// Reads the folder again in the background, before any read ahead;
    /// `dirChanged` when it differs from `shown`, nothing when the read
    /// fails. Nothing when it is waiting or being read already.
    pub(super) fn refresh(self: &Arc<Self>, dir: &DrivePath, shown: Vec<Item>) {
        {
            let mut queue = lock(&self.pool.queue);
            if queue.refresh.iter().any(|(waiting, _)| waiting == dir)
                || lock(&self.busy).contains(&dir.to_string())
            {
                return;
            }
            queue.refresh.push_back((dir.clone(), shown));
        }
        self.wake_workers();
    }

    /// Queues the subfolders of `dir` (listed as `items`) that need a
    /// read, in place of those still waiting.
    fn prefetch(self: &Arc<Self>, dir: &DrivePath, items: &[Item]) {
        let since = now() - STALE;
        let wanted: VecDeque<DrivePath> = {
            let mut store = self.store(&dir.remote);
            let subfolders = items.iter().filter(|item| item.dir).map(|item| dir.join(&item.name));
            subfolders.filter(|sub| !store.fresh(sub, since)).collect()
        };
        lock(&self.pool.queue).ahead = wanted;
        self.wake_workers();
    }

    /// Reads ahead in `dir`, listed as `items`, if it is still the folder
    /// a `list` asked for last: a slow read of one the user left does not
    /// replace the subfolders of the one shown.
    pub(super) fn prefetch_if_last(self: &Arc<Self>, dir: &DrivePath, items: &[Item]) {
        let last = lock(&self.last).as_ref() == Some(dir);
        if last {
            self.prefetch(dir, items);
        }
    }

    fn wake_workers(self: &Arc<Self>) {
        self.pool.wake.notify_all();
        if !self.pool.started.swap(true, Ordering::SeqCst) {
            for _ in 0..WORKERS {
                let cache = Arc::clone(self);
                std::thread::spawn(move || cache.work());
            }
        }
    }

    /// The next read, its folder claimed as it leaves the queue (so the
    /// cache never looks idle in between); one already being read is
    /// dropped.
    fn next(&self) -> Job {
        let mut queue = lock(&self.pool.queue);
        loop {
            match queue.pop() {
                Some(job) if self.claim(job.dir()) => return job,
                Some(_) => {}
                None => queue = self.pool.wake.wait(queue).unwrap_or_else(|poisoned| poisoned.into_inner()),
            }
        }
    }

    /// A worker: runs the queued reads, one at a time.
    fn work(self: Arc<Self>) {
        loop {
            let job = self.next();
            match &job {
                Job::Refresh(dir, shown) => self.read_shown(dir, shown),
                Job::Ahead(dir) => self.read_ahead(dir),
            }
            self.release(job.dir());
        }
    }

    /// A refresh: skipped when another read of the folder just ended.
    fn read_shown(self: &Arc<Self>, dir: &DrivePath, shown: &[Item]) {
        if !self.store(&dir.remote).fresh(dir, now() - RECHECK)
            && let Some((items, _)) = self.read_again(dir)
        {
            if differs(shown, &items) {
                (self.hooks.changed)(&dir.to_string());
            }
            self.prefetch_if_last(dir, &items);
        }
    }

    fn read_ahead(self: &Arc<Self>, dir: &DrivePath) {
        if !self.store(&dir.remote).fresh(dir, now() - STALE)
            && let Some((items, Some(old))) = self.read_again(dir)
            && differs(&old.items, &items)
        {
            (self.hooks.changed)(&dir.to_string());
        }
    }
}
