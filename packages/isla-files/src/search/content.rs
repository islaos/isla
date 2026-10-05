//! Content search: the first matching line of each text file, read with the
//! ripgrep libraries and scored below every name hit.

use std::collections::HashSet;
use std::path::{Path, PathBuf};
use std::sync::atomic::AtomicBool;

use grep_matcher::Matcher;
use grep_regex::{RegexMatcher, RegexMatcherBuilder};
use grep_searcher::sinks::Lossy;
use grep_searcher::{BinaryDetection, Searcher, SearcherBuilder};
use ignore::DirEntry;

use super::rank::{bonus, unix_now};
use super::walk::{Batch, metadata, walk};
use super::{Hit, Opts};

const CONTENT_MAX_BYTES: u64 = 5 * 1024 * 1024;
const CONTENT_MAX_HITS: usize = 50;
/// Longest `line` a content hit carries, in chars.
pub(super) const LINE_CHARS: usize = 160;
/// Content hits always rank below name hits.
pub(super) const CONTENT_MAX: i64 = 60;

/// Content search: the first line of each text file holding `needle`
/// (literal, case-insensitive). Files already found by name are skipped.
pub(super) fn search(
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
            move |dent: &DirEntry| visit(dent, &mut searcher, &matcher, named, now)
        },
        &mut |hit, batch| {
            batch.push(hit);
            found += 1;
            found < CONTENT_MAX_HITS
        },
    );
}

/// The content hit of one entry: a text file, not found by name, of a
/// readable size, holding the needle.
fn visit(
    dent: &DirEntry,
    searcher: &mut Searcher,
    matcher: &RegexMatcher,
    named: &HashSet<PathBuf>,
    now: i64,
) -> Option<Hit> {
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
    let line = first_match(searcher, matcher, dent.path())?;
    let bonus = bonus(dent.depth(), &meta, now, dent.path(), name) / 3;
    let score = (20 + bonus).min(CONTENT_MAX);
    Some(Hit { path: dent.path().to_owned(), meta, link, score, ranges: Vec::new(), line: Some(line) })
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
