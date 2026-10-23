//! GTK bookmarks (`$XDG_CONFIG_HOME/gtk-3.0/bookmarks`, the file Nautilus
//! and GTK file dialogs share): extra folders in the sidebar, and adding or
//! removing them the way GTK does.

#[cfg(test)]
mod tests;

use std::ffi::OsStr;
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::{DirBuilderExt, MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::sync::Mutex;

use anyhow::{Context, Result};
use percent_encoding::percent_decode_str;
use serde_json::Value;

use super::{display_name, place};
use crate::fs::{recents, sys, watch};

/// The bookmarks file.
pub fn file() -> PathBuf {
    sys::config_home().join("gtk-3.0/bookmarks")
}

#[derive(Debug, PartialEq)]
struct Bookmark {
    path: PathBuf,
    label: Option<String>,
}

/// One line, `file:///percent/encoded/path [label]`; None for anything
/// else (other schemes, other hosts, blank or malformed lines).
fn parse_line(line: &str) -> Option<Bookmark> {
    let line = line.trim_end_matches(['\n', '\r']);
    let (uri, label) = match line.split_once(' ') {
        Some((uri, label)) => (uri, Some(label)),
        None => (line, None),
    };
    let rest = uri.strip_prefix("file://")?;
    let path = rest.strip_prefix("localhost").unwrap_or(rest);
    if !path.starts_with('/') {
        return None;
    }
    let bytes: Vec<u8> = percent_decode_str(path).collect();
    let label = label.map(str::trim).filter(|l| !l.is_empty()).map(str::to_owned);
    // Normalised (no trailing slash, no `//` or `/./`) to match other paths.
    let path = Path::new(OsStr::from_bytes(&bytes)).components().collect();
    Some(Bookmark { path, label })
}

/// The file's lines, each with its line break.
fn lines(text: &[u8]) -> impl Iterator<Item = &[u8]> {
    text.split_inclusive(|&b| b == b'\n')
}

fn is_for(line: &[u8], path: &Path) -> bool {
    std::str::from_utf8(line).ok().and_then(parse_line).is_some_and(|mark| mark.path == path)
}

/// Places for the bookmarked folders that exist, in the file's order,
/// skipping the paths in `seen` (already in the sidebar) and repeats.
fn bookmark_places(text: &[u8], mut seen: Vec<PathBuf>) -> Vec<Value> {
    let mut list = Vec::new();
    let marks = lines(text).filter_map(|line| std::str::from_utf8(line).ok().and_then(parse_line));
    for mark in marks {
        if seen.contains(&mark.path) || !mark.path.is_dir() {
            continue;
        }
        let name = mark.label.unwrap_or_else(|| display_name(&mark.path));
        list.push(place(&name, &mark.path.to_string_lossy(), "folder", "bookmark"));
        seen.push(mark.path);
    }
    list
}

/// The bookmark places, after `seen`.
pub(super) fn places(seen: Vec<PathBuf>) -> Vec<Value> {
    bookmark_places(&std::fs::read(file()).unwrap_or_default(), seen)
}

/// `text` with `path` appended as GTK writes it (no label, since ours
/// would be the folder's name); None when it is already there.
fn with_bookmark(text: &[u8], path: &Path) -> Option<Vec<u8>> {
    if lines(text).any(|line| is_for(line, path)) {
        return None;
    }
    let mut out = text.to_vec();
    if !out.is_empty() && !out.ends_with(b"\n") {
        out.push(b'\n');
    }
    out.extend_from_slice(crate::thumbs::uri_for(path).as_bytes());
    out.push(b'\n');
    Some(out)
}

/// `text` without the lines for `path`, every other line byte for byte;
/// None when there is none.
fn without_bookmark(text: &[u8], path: &Path) -> Option<Vec<u8>> {
    let mut out = Vec::with_capacity(text.len());
    let mut removed = false;
    for line in lines(text) {
        if is_for(line, path) {
            removed = true;
        } else {
            out.extend_from_slice(line);
        }
    }
    removed.then_some(out)
}

/// Applies `change` to the bookmarks in `file` the way GLib saves it: a
/// symlink (a config manager's) is written through, a file this user may
/// not write fails rather than being replaced, an existing file keeps its
/// permissions, and a new one gets a private `gtk-3.0`.
fn edit_file(file: &Path, change: impl FnOnce(&[u8]) -> Option<Vec<u8>>) -> Result<()> {
    static WRITING: Mutex<()> = Mutex::new(());
    let _guard = sys::lock(&WRITING);
    let target = std::fs::canonicalize(file).unwrap_or_else(|_| file.to_path_buf());
    let text = match std::fs::read(&target) {
        Ok(text) => text,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Vec::new(),
        Err(e) => return Err(e).context("reading the GTK bookmarks"),
    };
    let Some(updated) = change(&text) else { return Ok(()) };
    let mode = std::fs::metadata(&target).ok().map(|meta| meta.mode() & 0o7777);
    if mode.is_some() && !sys::writable(&target) {
        return Err(sys::io_err(std::io::Error::from(std::io::ErrorKind::PermissionDenied), &target));
    }
    if let Some(dir) = target.parent() {
        std::fs::DirBuilder::new().recursive(true).mode(0o700).create(dir)?;
    }
    recents::write_atomic(&target, &updated, mode.unwrap_or(0o666))?;
    if let Some(mode) = mode {
        // The umask may have narrowed it on creation.
        std::fs::set_permissions(&target, std::fs::Permissions::from_mode(mode))?;
    }
    Ok(())
}

/// Bookmarks `path`; already bookmarked is fine. Places are re-sent even
/// on an error, which may come after the file changed.
pub fn add(path: &Path) -> Result<()> {
    let result = edit_file(&file(), |text| with_bookmark(text, path));
    watch::places_changed();
    result
}

/// Drops the bookmark of `path`; not bookmarked is fine. Places are
/// re-sent even on an error, as for `add`.
pub fn remove(path: &Path) -> Result<()> {
    let result = edit_file(&file(), |text| without_bookmark(text, path));
    watch::places_changed();
    result
}
