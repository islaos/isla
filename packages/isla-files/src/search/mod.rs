//! Filename and content search. PROTOCOL.md, "Search, recents".
//!
//! Each search walks its root on a few threads with the `ignore` crate
//! (hidden and gitignore rules, plus caches and build trees nobody looks
//! for) and streams scored hits in batches. Content search runs after the
//! names, with the ripgrep libraries, on text files only.

mod content;
mod query;
mod rank;
#[cfg(test)]
mod tests;
mod walk;

use std::cmp::Reverse;
use std::collections::HashSet;
use std::fs::Metadata;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};

use ignore::DirEntry;
use serde_json::{Value, json};

use crate::proto::{Handled, Req};
use query::{NameQuery, fold};
use rank::{bonus, unix_now};
use walk::{Batch, metadata, walk};

/// Searches running at once; a new one cancels the oldest.
const MAX_RUNNING: usize = 4;
const DEFAULT_LIMIT: u64 = 200;
/// Content search needs a query this long to be worth reading files.
const CONTENT_MIN_CHARS: usize = 3;

#[derive(Clone, Debug)]
pub struct Opts {
    pub hidden: bool,
    pub content: bool,
    pub limit: usize,
}

impl Default for Opts {
    fn default() -> Self {
        Opts { hidden: false, content: false, limit: DEFAULT_LIMIT as usize }
    }
}

/// One result. `ranges` are [start, end) char offsets into the name;
/// `line` is set for content hits (text, 1-based line number).
pub struct Hit {
    pub path: PathBuf,
    pub meta: Metadata,
    pub link: bool,
    pub score: i64,
    pub ranges: Vec<[usize; 2]>,
    pub line: Option<(String, u64)>,
}

impl Hit {
    /// The Entry plus `score`, `ranges` and, for content hits, `line` and
    /// `lineNo`.
    fn to_json(&self) -> Option<Value> {
        let mut value = crate::entry::entry_from(&self.path, &self.meta, self.link, false)?;
        let map = value.as_object_mut()?;
        map.insert("score".into(), json!(self.score));
        map.insert("ranges".into(), json!(self.ranges));
        if let Some((line, number)) = &self.line {
            map.insert("line".into(), json!(line));
            map.insert("lineNo".into(), json!(number));
        }
        Some(value)
    }
}

/// Searches in flight, oldest first, with their cancel flags.
static RUNNING: Mutex<Vec<(u64, Arc<AtomicBool>)>> = Mutex::new(Vec::new());

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "search" => start(req),
        "cancelSearch" => {
            let id = req.u64("search", 0);
            let running = RUNNING.lock().unwrap_or_else(|e| e.into_inner());
            if let Some((_, flag)) = running.iter().find(|(search, _)| *search == id) {
                flag.store(true, Ordering::Relaxed);
            }
            drop(running);
            req.ok(json!({}));
        }
        _ => return Err(req),
    }
    Ok(())
}

fn start(req: Req) {
    let query = req.str_or("query", "");
    let root = match req.opt_str("root") {
        Some(root) if !root.is_empty() => expand(&root),
        _ => crate::entry::home(),
    };
    if !root.is_dir() {
        req.err(format!("{} is not a folder", root.display()));
        return;
    }
    let opts = Opts {
        hidden: req.bool("hidden", false),
        content: req.bool("content", false),
        limit: req.u64("limit", DEFAULT_LIMIT).max(1) as usize,
    };
    let id = crate::proto::next_id();
    let cancel = Arc::new(AtomicBool::new(false));
    {
        let mut running = RUNNING.lock().unwrap_or_else(|e| e.into_inner());
        while running.len() >= MAX_RUNNING {
            let (_, oldest) = running.remove(0);
            oldest.store(true, Ordering::Relaxed);
        }
        running.push((id, cancel.clone()));
    }
    // The reply goes out before the thread can send its first batch.
    req.ok(json!({ "search": id }));
    std::thread::spawn(move || {
        run(&root, &query, &opts, &cancel, &mut |hits, done| {
            let hits: Vec<Value> = hits.iter().filter_map(Hit::to_json).collect();
            crate::proto::event("searchResults", json!({ "search": id, "hits": hits, "done": done }));
        });
        RUNNING.lock().unwrap_or_else(|e| e.into_inner()).retain(|(search, _)| *search != id);
    });
}

/// `~` and `~/x` relative to home; anything else as given.
fn expand(root: &str) -> PathBuf {
    match root.strip_prefix('~') {
        Some("") => crate::entry::home(),
        Some(rest) if rest.starts_with('/') => crate::entry::home().join(&rest[1..]),
        _ => PathBuf::from(root),
    }
}

/// Every hit at once, best first (tests and callers that do not stream).
#[cfg_attr(not(test), allow(dead_code))]
pub fn search_blocking(root: &Path, query: &str, opts: &Opts) -> Vec<Hit> {
    let mut all = Vec::new();
    run(root, query, opts, &AtomicBool::new(false), &mut |hits, _| all.extend(hits));
    all.sort_by_key(|hit| Reverse(hit.score));
    all
}

/// Runs a search, handing batches of hits to `emit`; the last call has
/// `done` set, also when the search was cancelled or found nothing.
pub fn run(root: &Path, query: &str, opts: &Opts, cancel: &AtomicBool, emit: &mut dyn FnMut(Vec<Hit>, bool)) {
    let mut batch = Batch::new(emit);
    let mut named: HashSet<PathBuf> = HashSet::new();
    if let Some(names) = NameQuery::new(query) {
        let now = unix_now();
        let mut found = 0;
        walk(
            root,
            opts,
            cancel,
            &mut batch,
            &|| {
                let names = &names;
                let (mut orig, mut folded) = (Vec::new(), Vec::new());
                move |dent: &DirEntry| {
                    let name = dent.file_name().to_str()?;
                    orig.clear();
                    orig.extend(name.chars());
                    folded.clear();
                    folded.extend(orig.iter().map(|&c| fold(c)));
                    let (base, ranges) = names.score(&orig, &folded)?;
                    let (meta, link) = metadata(dent)?;
                    let bonus = bonus(dent.depth(), &meta, now, dent.path(), name);
                    Some(Hit {
                        path: dent.path().to_owned(),
                        meta,
                        link,
                        score: base + bonus,
                        ranges,
                        line: None,
                    })
                }
            },
            &mut |hit, batch| {
                named.insert(hit.path.clone());
                batch.push(hit);
                found += 1;
                found < opts.limit
            },
        );
    }
    let needle = query.trim();
    if opts.content && needle.chars().count() >= CONTENT_MIN_CHARS && !cancel.load(Ordering::Relaxed) {
        content::search(root, needle, opts, cancel, &named, &mut batch);
    }
    batch.flush(true);
}
