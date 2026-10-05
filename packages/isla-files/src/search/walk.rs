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

/// Walks `root` in parallel. Every walker thread gets its own visitor from
/// `visitor` (to keep buffers and searchers per thread); its hits come back
/// to this thread, where `take` queues them and returns false to stop.
pub(super) fn walk<V>(
    root: &Path,
    opts: &Opts,
    cancel: &AtomicBool,
    batch: &mut Batch,
    visitor: &(dyn Fn() -> V + Sync),
    take: &mut dyn FnMut(Hit, &mut Batch) -> bool,
) where
    V: FnMut(&DirEntry) -> Option<Hit> + Send,
{
    let walker = builder(root, opts.hidden).build_parallel();
    let stop = AtomicBool::new(false);
    let (tx, rx) = mpsc::channel::<Hit>();
    std::thread::scope(|scope| {
        let stop = &stop;
        scope.spawn(move || {
            walker.run(|| {
                let tx = tx.clone();
                let mut visit = visitor();
                Box::new(move |result| {
                    if stop.load(Ordering::Relaxed) || cancel.load(Ordering::Relaxed) {
                        return WalkState::Quit;
                    }
                    let Ok(dent) = result else { return WalkState::Continue };
                    if dent.depth() == 0 {
                        return WalkState::Continue;
                    }
                    if let Some(hit) = visit(&dent)
                        && tx.send(hit).is_err()
                    {
                        return WalkState::Quit;
                    }
                    WalkState::Continue
                })
            });
        });
        loop {
            match rx.recv_timeout(batch.wait()) {
                Ok(hit) => {
                    if !take(hit, batch) {
                        break;
                    }
                }
                Err(RecvTimeoutError::Timeout) => {}
                Err(RecvTimeoutError::Disconnected) => break,
            }
            if cancel.load(Ordering::Relaxed) {
                break;
            }
            batch.tick();
        }
        // Walkers see the flag or a closed channel and wind down.
        stop.store(true, Ordering::Relaxed);
        drop(rx);
    });
}

fn builder(root: &Path, hidden: bool) -> WalkBuilder {
    let home = crate::entry::home();
    // Trees never searched unless the search starts inside them: caches,
    // the trash, kernel file systems and the Nix store.
    let skip: Vec<PathBuf> = [
        home.join(".cache"),
        home.join(".local/share/Trash"),
        PathBuf::from("/proc"),
        PathBuf::from("/sys"),
        PathBuf::from("/dev"),
        PathBuf::from("/nix/store"),
    ]
    .into_iter()
    .filter(|dir| !root.starts_with(dir))
    .collect();
    let mut builder = WalkBuilder::new(root);
    builder
        .hidden(!hidden)
        .ignore(true)
        .git_ignore(true)
        .git_global(true)
        .git_exclude(true)
        .parents(true)
        // .gitignore files count outside repositories too, as people expect.
        .require_git(false)
        .follow_links(false)
        .threads(WALK_THREADS)
        .filter_entry(move |dent| {
            if dent.depth() == 0 || !dent.file_type().is_some_and(|t| t.is_dir()) {
                return true;
            }
            let name = dent.file_name();
            !SKIP_NAMES.iter().any(|skip| name == *skip) && !skip.iter().any(|dir| dent.path() == dir)
        });
    builder
}
