//! The parallel tree walk behind every search, its skip rules, and the
//! batching of hits on their way to the caller.

use std::cmp::Reverse;
use std::fs::Metadata;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{self, RecvTimeoutError};
use std::time::{Duration, Instant};

use ignore::{DirEntry, WalkBuilder, WalkState};

use super::{Hit, Opts};

/// Hits are sent in batches this far apart.
const BATCH: Duration = Duration::from_millis(60);
const WALK_THREADS: usize = 4;
/// Directories skipped wherever they are: dependency and build trees and
/// version control internals, never what someone looks for by name.
const SKIP_NAMES: &[&str] = &["node_modules", ".git", "target"];

/// Hits waiting to be sent, flushed every `BATCH`.
pub(super) struct Batch<'a> {
    emit: &'a mut dyn FnMut(Vec<Hit>, bool),
    pending: Vec<Hit>,
    last: Instant,
}

impl<'a> Batch<'a> {
    pub(super) fn new(emit: &'a mut dyn FnMut(Vec<Hit>, bool)) -> Self {
        Batch { emit, pending: Vec::new(), last: Instant::now() }
    }

    pub(super) fn push(&mut self, hit: Hit) {
        self.pending.push(hit);
        self.tick();
    }

    fn tick(&mut self) {
        if !self.pending.is_empty() && self.last.elapsed() >= BATCH {
            self.flush(false);
        }
    }

    /// How long the collector may sleep before the next flush is due.
    fn wait(&self) -> Duration {
        if self.pending.is_empty() { BATCH } else { BATCH.saturating_sub(self.last.elapsed()) }
    }

    pub(super) fn flush(&mut self, done: bool) {
        let mut hits = std::mem::take(&mut self.pending);
        hits.sort_by_key(|hit| Reverse(hit.score));
        (self.emit)(hits, done);
        self.last = Instant::now();
    }
}

/// Metadata of an entry, of the target for a symlink (a dangling one
/// reports itself), and whether it is a link.
pub(super) fn metadata(dent: &DirEntry) -> Option<(Metadata, bool)> {
    let meta = dent.metadata().ok()?;
    if meta.file_type().is_symlink() {
        Some((std::fs::metadata(dent.path()).unwrap_or(meta), true))
    } else {
        Some((meta, false))
    }
}

mod parallel;
pub(super) use parallel::*;
