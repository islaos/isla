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

mod serve;
pub use serve::*;
