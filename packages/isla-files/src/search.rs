//! Filename and content search. PROTOCOL.md, "Search, recents".
//!
//! Each search walks its root on a few threads with the `ignore` crate
//! (hidden and gitignore rules, plus caches and build trees nobody looks
//! for) and streams scored hits in batches. Content search runs after the
//! names, with the ripgrep libraries, on text files only.

use std::cmp::Reverse;
use std::collections::HashSet;
use std::fs::Metadata;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{self, RecvTimeoutError};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use grep_matcher::Matcher;
use grep_regex::{RegexMatcher, RegexMatcherBuilder};
use grep_searcher::sinks::Lossy;
use grep_searcher::{BinaryDetection, Searcher, SearcherBuilder};
use ignore::{DirEntry, WalkBuilder, WalkState};
use serde_json::{Value, json};

use crate::proto::{Handled, Req};

/// Hits are sent in batches this far apart.
const BATCH: Duration = Duration::from_millis(60);
/// Searches running at once; a new one cancels the oldest.
const MAX_RUNNING: usize = 4;
const WALK_THREADS: usize = 4;
const DEFAULT_LIMIT: u64 = 200;
/// Content search needs a query this long to be worth reading files.
const CONTENT_MIN_CHARS: usize = 3;
const CONTENT_MAX_BYTES: u64 = 5 * 1024 * 1024;
const CONTENT_MAX_HITS: usize = 50;
/// Longest `line` a content hit carries, in chars.
const LINE_CHARS: usize = 160;
/// Directories skipped wherever they are: dependency and build trees and
/// version control internals, never what someone looks for by name.
const SKIP_NAMES: &[&str] = &["node_modules", ".git", "target"];

// Base scores of a name match. The bonuses (depth, recency, folders) add
// at most 115, less than the gap between two classes, so the class always
// decides first.
const EXACT: i64 = 1000;
const STEM: i64 = 900;
const PREFIX: i64 = 800;
const BOUNDARY: i64 = 600;
const SUBSTRING: i64 = 400;
const FUZZY_MIN: i64 = 150;
const FUZZY_MAX: i64 = 300;
/// Content hits always rank below name hits.
const CONTENT_MAX: i64 = 60;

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
    let mut batch = Batch { emit, pending: Vec::new(), last: Instant::now() };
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
        content(root, needle, opts, cancel, &named, &mut batch);
    }
    batch.flush(true);
}

/// Content search: the first line of each text file holding `needle`
/// (literal, case-insensitive). Files already found by name are skipped.
fn content(
    root: &Path,
    needle: &str,
    opts: &Opts,
    cancel: &AtomicBool,
    named: &HashSet<PathBuf>,
    batch: &mut Batch,
) {
    let matcher = match RegexMatcherBuilder::new()
        .case_insensitive(true)
        .fixed_strings(true)
        .line_terminator(Some(b'\n'))
        .build(needle)
    {
        Ok(matcher) => matcher,
        Err(error) => {
            eprintln!("isla-files: content search: {error}");
            return;
        }
    };
    let now = unix_now();
    let mut found = 0;
    walk(
        root,
        opts,
        cancel,
        batch,
        &|| {
            let matcher = matcher.clone();
            let mut searcher =
                SearcherBuilder::new().binary_detection(BinaryDetection::quit(0)).line_number(true).build();
            move |dent: &DirEntry| {
                if !dent.file_type()?.is_file() || named.contains(dent.path()) {
                    return None;
                }
                let name = dent.file_name().to_str()?;
                if !text_like(name) {
                    return None;
                }
                let (meta, link) = metadata(dent)?;
                if meta.len() == 0 || meta.len() > CONTENT_MAX_BYTES {
                    return None;
                }
                let line = first_match(&mut searcher, &matcher, dent.path())?;
                let bonus = bonus(dent.depth(), &meta, now, dent.path(), name) / 3;
                let score = (20 + bonus).min(CONTENT_MAX);
                Some(Hit {
                    path: dent.path().to_owned(),
                    meta,
                    link,
                    score,
                    ranges: Vec::new(),
                    line: Some(line),
                })
            }
        },
        &mut |hit, batch| {
            batch.push(hit);
            found += 1;
            found < CONTENT_MAX_HITS
        },
    );
}

/// Files worth reading for text: anything not known to be media or a
/// container. Binary files that slip through stop at their first NUL.
fn text_like(name: &str) -> bool {
    let mime = crate::entry::mime_of(name, false);
    match crate::entry::kind_of(name, &mime, false, false) {
        "image" | "video" | "audio" | "pdf" | "archive" | "font" | "document" | "presentation" => false,
        "spreadsheet" => mime.starts_with("text/"),
        _ => true,
    }
}

/// Line number and trimmed text of the first match in `path`.
fn first_match(searcher: &mut Searcher, matcher: &RegexMatcher, path: &Path) -> Option<(String, u64)> {
    let mut found = None;
    let sink = Lossy(|number, line: &str| {
        found = Some((snippet(matcher, line), number));
        Ok(false)
    });
    // Unreadable files simply have no match.
    let _ = searcher.search_path(matcher, path, sink);
    found
}

/// At most `LINE_CHARS` chars of `line` around the match, cut on char
/// boundaries, without the line ending or surrounding blanks.
fn snippet(matcher: &RegexMatcher, line: &str) -> String {
    let line = line.trim_end_matches(['\n', '\r']);
    let chars: Vec<char> = line.chars().collect();
    if chars.len() <= LINE_CHARS {
        return line.trim().to_owned();
    }
    let at_byte = matcher.find(line.as_bytes()).ok().flatten().map_or(0, |m| m.start());
    let at = line[..at_byte.min(line.len())].chars().count();
    // Some context before the match, the rest after it.
    let start = at.saturating_sub(40).min(chars.len() - LINE_CHARS);
    let window: String = chars[start..start + LINE_CHARS].iter().collect();
    window.trim().to_owned()
}

/// Metadata of an entry, of the target for a symlink (a dangling one
/// reports itself), and whether it is a link.
fn metadata(dent: &DirEntry) -> Option<(Metadata, bool)> {
    let meta = dent.metadata().ok()?;
    if meta.file_type().is_symlink() {
        Some((std::fs::metadata(dent.path()).unwrap_or(meta), true))
    } else {
        Some((meta, false))
    }
}

fn unix_now() -> i64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_secs() as i64)
}

/// What lifts a hit inside its class: shallow, recently changed, a folder;
/// long paths and hidden names sink a little. Never more than 115.
fn bonus(depth: usize, meta: &Metadata, now: i64, path: &Path, name: &str) -> i64 {
    let depth_bonus = (70 - 10 * depth as i64).clamp(0, 60);
    let age_days = (now - meta.mtime()).max(0) / 86_400;
    let recent = if age_days < 30 { 40 * (30 - age_days) / 30 } else { 0 };
    let folder = if meta.is_dir() { 15 } else { 0 };
    let long = (path.as_os_str().len() as i64 / 10).min(40);
    let hidden = if name.starts_with('.') { 20 } else { 0 };
    depth_bonus + recent + folder - long - hidden
}

/// Hits waiting to be sent, flushed every `BATCH`.
struct Batch<'a> {
    emit: &'a mut dyn FnMut(Vec<Hit>, bool),
    pending: Vec<Hit>,
    last: Instant,
}

impl Batch<'_> {
    fn push(&mut self, hit: Hit) {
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

    fn flush(&mut self, done: bool) {
        let mut hits = std::mem::take(&mut self.pending);
        hits.sort_by_key(|hit| Reverse(hit.score));
        (self.emit)(hits, done);
        self.last = Instant::now();
    }
}

/// Walks `root` in parallel. Every walker thread gets its own visitor from
/// `visitor` (to keep buffers and searchers per thread); its hits come back
/// to this thread, where `take` queues them and returns false to stop.
fn walk<V>(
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

/// Lower case without accents, one char in, one char out, so offsets into
/// the folded name are offsets into the real one.
fn fold(c: char) -> char {
    let c = if c.is_ascii() { c.to_ascii_lowercase() } else { c.to_lowercase().next().unwrap_or(c) };
    match c {
        'à' | 'á' | 'â' | 'ã' | 'ä' | 'å' | 'ā' | 'ă' | 'ą' => 'a',
        'ç' | 'ć' | 'č' => 'c',
        'ď' | 'đ' => 'd',
        'è' | 'é' | 'ê' | 'ë' | 'ē' | 'ė' | 'ę' | 'ě' => 'e',
        'ğ' => 'g',
        'ì' | 'í' | 'î' | 'ï' | 'ī' | 'į' | 'ı' => 'i',
        'ł' => 'l',
        'ñ' | 'ń' | 'ň' => 'n',
        'ò' | 'ó' | 'ô' | 'õ' | 'ö' | 'ø' | 'ō' | 'ő' => 'o',
        'ř' => 'r',
        'ś' | 'š' | 'ş' => 's',
        'ť' => 't',
        'ù' | 'ú' | 'û' | 'ü' | 'ū' | 'ů' | 'ű' | 'ų' => 'u',
        'ý' | 'ÿ' => 'y',
        'ź' | 'ż' | 'ž' => 'z',
        _ => c,
    }
}

/// A folded query: the whole of it and its whitespace separated tokens.
struct NameQuery {
    whole: Vec<char>,
    tokens: Vec<Vec<char>>,
}

impl NameQuery {
    fn new(query: &str) -> Option<NameQuery> {
        let tokens: Vec<Vec<char>> =
            query.split_whitespace().map(|t| t.chars().map(fold).collect()).collect();
        if tokens.is_empty() {
            return None;
        }
        let whole = tokens.join(&' ');
        Some(NameQuery { whole, tokens })
    }

    /// Base score and matched spans of a name (`orig` its chars, `folded`
    /// the same folded). The whole query as typed matches best; otherwise
    /// every token must appear, or a single token may match fuzzily.
    fn score(&self, orig: &[char], folded: &[char]) -> Option<(i64, Vec<[usize; 2]>)> {
        if let Some(found) = literal(&self.whole, orig, folded) {
            return Some(found);
        }
        if self.tokens.len() == 1 {
            return fuzzy(&self.tokens[0], orig, folded);
        }
        let mut total = 0;
        let mut ranges = Vec::new();
        for token in &self.tokens {
            let (score, spans) = literal(token, orig, folded)?;
            total += score;
            ranges.extend(spans);
        }
        Some((total / self.tokens.len() as i64 - 50, merge(ranges)))
    }
}

/// `query` as a substring of the name, classed exact, stem (the name
/// without its extension), prefix, word start or anywhere.
fn literal(query: &[char], orig: &[char], folded: &[char]) -> Option<(i64, Vec<[usize; 2]>)> {
    let (n, m) = (folded.len(), query.len());
    if m == 0 || m > n {
        return None;
    }
    if folded == query {
        return Some((EXACT, vec![[0, n]]));
    }
    if let Some(dot) = orig.iter().rposition(|&c| c == '.')
        && dot == m
        && folded[..dot] == *query
    {
        return Some((STEM, vec![[0, dot]]));
    }
    let mut best: Option<(i64, usize)> = None;
    for at in 0..=n - m {
        if folded[at..at + m] != *query {
            continue;
        }
        let class = if at == 0 {
            PREFIX
        } else if boundary(orig, at) {
            BOUNDARY
        } else {
            SUBSTRING
        };
        if best.is_none_or(|(score, _)| class > score) {
            best = Some((class, at));
        }
        if class >= BOUNDARY {
            break;
        }
    }
    best.map(|(score, at)| (score, vec![[at, at + m]]))
}

/// Whether a word starts at `at`: after a separator, at a lower to upper
/// case step (camelCase) or between letters and digits.
fn boundary(orig: &[char], at: usize) -> bool {
    if at == 0 {
        return true;
    }
    let (prev, cur) = (orig[at - 1], orig[at]);
    !prev.is_alphanumeric()
        || (prev.is_lowercase() && cur.is_uppercase())
        || (prev.is_numeric() != cur.is_numeric())
}

/// `query` as a subsequence of the name, in the tightest place it fits.
/// Only for queries of 3+ chars and spans up to 4x the query, else nearly
/// every long name would match. Scores below any substring match.
fn fuzzy(query: &[char], orig: &[char], folded: &[char]) -> Option<(i64, Vec<[usize; 2]>)> {
    let m = query.len();
    if m < 3 || m > folded.len() {
        return None;
    }
    let mut best: Option<Vec<usize>> = None;
    for start in (0..folded.len()).filter(|&i| folded[i] == query[0]) {
        let mut positions = vec![start];
        let mut i = start + 1;
        for &c in &query[1..] {
            while i < folded.len() && folded[i] != c {
                i += 1;
            }
            if i == folded.len() {
                break;
            }
            positions.push(i);
            i += 1;
        }
        if positions.len() < m {
            // Later starts only have less room.
            break;
        }
        let span = positions[m - 1] - positions[0];
        if best.as_ref().is_none_or(|b| span < b[m - 1] - b[0]) {
            best = Some(positions);
        }
    }
    let positions = best?;
    if positions[m - 1] - positions[0] + 1 > 4 * m {
        return None;
    }
    let adjacent = positions.windows(2).filter(|w| w[1] == w[0] + 1).count() as i64;
    let starts = positions.iter().filter(|&&p| boundary(orig, p)).count() as i64;
    let score = (FUZZY_MIN + 10 * adjacent + 10 * starts).min(FUZZY_MAX);
    Some((score, merge(positions.iter().map(|&p| [p, p + 1]).collect())))
}

/// Sorted spans with overlapping and touching ones joined.
fn merge(mut spans: Vec<[usize; 2]>) -> Vec<[usize; 2]> {
    spans.sort_unstable();
    let mut out: Vec<[usize; 2]> = Vec::with_capacity(spans.len());
    for span in spans {
        match out.last_mut() {
            Some(last) if span[0] <= last[1] => last[1] = last[1].max(span[1]),
            _ => out.push(span),
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tree(files: &[&str]) -> tempfile::TempDir {
        let dir = tempfile::tempdir().unwrap();
        for file in files {
            let path = dir.path().join(file);
            std::fs::create_dir_all(path.parent().unwrap()).unwrap();
            std::fs::write(&path, b"x").unwrap();
        }
        dir
    }

    fn names(hits: &[Hit]) -> Vec<String> {
        hits.iter().map(|h| h.path.file_name().unwrap().to_string_lossy().into_owned()).collect()
    }

    fn query_ranges(name: &str, query: &str) -> Option<(i64, Vec<[usize; 2]>)> {
        let orig: Vec<char> = name.chars().collect();
        let folded: Vec<char> = orig.iter().map(|&c| fold(c)).collect();
        NameQuery::new(query)?.score(&orig, &folded)
    }

    #[test]
    fn scoring_order() {
        let dir = tree(&[
            "r_e_p_o_r_t.txt",
            "myreport.txt",
            "my-report.txt",
            "report-2024.txt",
            "report",
            "other.txt",
        ]);
        let hits = search_blocking(dir.path(), "report", &Opts::default());
        assert_eq!(
            names(&hits),
            ["report", "report-2024.txt", "my-report.txt", "myreport.txt", "r_e_p_o_r_t.txt"]
        );
        // The class decides, whatever the bonuses.
        assert!(
            hits.windows(2).all(|w| w[0].score - w[1].score >= 50),
            "{:?}",
            hits.iter().map(|h| h.score).collect::<Vec<_>>()
        );
    }

    #[test]
    fn camel_case_and_digits_are_word_starts() {
        assert_eq!(query_ranges("myReport.txt", "report").unwrap().0, BOUNDARY);
        assert_eq!(query_ranges("scan2024.pdf", "2024").unwrap().0, BOUNDARY);
        assert_eq!(query_ranges("notes.md", "notes").unwrap().0, STEM);
    }

    #[test]
    fn multi_token() {
        let dir = tree(&["annual report 2024.pdf", "report.pdf", "annual.pdf", "x/annual-sales/report.txt"]);
        let hits = search_blocking(dir.path(), "report annual", &Opts::default());
        assert_eq!(names(&hits), ["annual report 2024.pdf"]);
        assert_eq!(hits[0].ranges, [[0, 6], [7, 13]]);
        // Typed in order, the phrase itself matches as a prefix.
        let (score, ranges) = query_ranges("annual report 2024.pdf", "annual  REPORT").unwrap();
        assert_eq!((score, ranges), (PREFIX, vec![[0, 13]]));
    }

    #[test]
    fn ranges_in_non_ascii_names() {
        assert_eq!(query_ranges("Relatório Final.odt", "relatorio fin").unwrap(), (PREFIX, vec![[0, 13]]));
        assert_eq!(query_ranges("café.txt", "CAFE").unwrap(), (STEM, vec![[0, 4]]));
        // Offsets count chars, not bytes: the emoji is one char.
        assert_eq!(query_ranges("😀 Notas.txt", "notas").unwrap(), (BOUNDARY, vec![[2, 7]]));
        assert_eq!(query_ranges("São Paulo ação.txt", "acao").unwrap(), (BOUNDARY, vec![[10, 14]]));
        // Fuzzy: the tightest alignment wins, offsets still in chars.
        let (score, ranges) = query_ranges("Ñandú_über.md", "ndub").unwrap();
        assert!((FUZZY_MIN..=FUZZY_MAX).contains(&score));
        assert_eq!(ranges, [[2, 5], [7, 8]]);
        let wide = format!("é{}bc.txt", "_".repeat(20));
        assert!(query_ranges(&wide, "ebc").is_none(), "spans wider than 4x the query do not match");
    }

    #[test]
    fn fuzzy_needs_three_chars() {
        assert!(query_ranges("a_b_c.txt", "ab").is_none());
        assert!(query_ranges("a_b_c.txt", "abc").is_some());
    }

    #[test]
    fn ignore_rules() {
        let dir = tree(&[
            ".gitignore",
            "notes.txt",
            "secret-notes.txt",
            "node_modules/pkg/notes-pkg.txt",
            "target/debug/notes-build.txt",
            ".git/notes-git.txt",
            ".hidden/notes-h.txt",
            ".notes-dot.txt",
        ]);
        std::fs::write(dir.path().join(".gitignore"), "secret*\n").unwrap();
        let mut found = names(&search_blocking(dir.path(), "notes", &Opts::default()));
        assert_eq!(found, ["notes.txt"]);
        let hidden = Opts { hidden: true, ..Opts::default() };
        found = names(&search_blocking(dir.path(), "notes", &hidden));
        found.sort();
        assert_eq!(found, [".notes-dot.txt", "notes-h.txt", "notes.txt"]);
    }

    #[test]
    fn limit_stops_the_walk() {
        let dir = tree(&["a1.txt", "a2.txt", "a3.txt", "a4.txt", "a5.txt"]);
        let opts = Opts { limit: 2, ..Opts::default() };
        assert_eq!(search_blocking(dir.path(), "a", &opts).len(), 2);
    }

    #[test]
    fn content_search() {
        let dir = tree(&[]);
        let root = dir.path();
        std::fs::write(root.join("a.txt"), "first\n   the Needle is here  \nlast needle\n").unwrap();
        std::fs::write(root.join("b.bin"), b"\x00\x01needle\n").unwrap();
        std::fs::write(root.join("needle.md"), "no match inside\n").unwrap();
        std::fs::write(root.join("photo.png"), "needle\n").unwrap();
        std::fs::create_dir(root.join("deep")).unwrap();
        let long = format!("{}NEEDLE{}\n", "a".repeat(300), "é".repeat(300));
        std::fs::write(root.join("deep/long.rs"), long).unwrap();

        let opts = Opts { content: true, ..Opts::default() };
        let hits = search_blocking(root, "needle", &opts);
        assert_eq!(names(&hits)[0], "needle.md");
        assert!(hits[0].line.is_none());
        let content: Vec<&Hit> = hits.iter().filter(|h| h.line.is_some()).collect();
        let mut found: Vec<String> =
            content.iter().map(|h| h.path.file_name().unwrap().to_string_lossy().into_owned()).collect();
        found.sort();
        assert_eq!(found, ["a.txt", "long.rs"]);
        let a = content.iter().find(|h| h.path.ends_with("a.txt")).unwrap();
        assert_eq!(a.line.as_ref().unwrap(), &("the Needle is here".to_owned(), 2));
        let long = content.iter().find(|h| h.path.ends_with("long.rs")).unwrap();
        let (line, number) = long.line.as_ref().unwrap();
        assert_eq!(*number, 1);
        assert!(line.chars().count() <= LINE_CHARS);
        assert!(line.contains("NEEDLE"));
        assert!(content.iter().all(|h| h.score < hits[0].score && h.score <= CONTENT_MAX));
        // Short queries skip content search.
        let hits = search_blocking(root, "ne", &opts);
        assert!(hits.iter().all(|h| h.line.is_none()));
    }

    #[test]
    fn cancelled_search_still_finishes() {
        let dir = tree(&["a.txt"]);
        let cancel = AtomicBool::new(true);
        let mut calls = Vec::new();
        run(dir.path(), "a", &Opts::default(), &cancel, &mut |hits, done| calls.push((hits.len(), done)));
        assert_eq!(calls.last().map(|c| c.1), Some(true));
    }
}
