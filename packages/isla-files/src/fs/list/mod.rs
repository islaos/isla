//! Browsing: `list`, `stat`, `du`, `complete`.

#[cfg(test)]
mod tests;

use std::ffi::CString;
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow};
use serde_json::{Value, json};

use super::{recents, sys, trash};
use crate::entry::{entry, home};

/// The `list` reply for a directory, `recent:`, `trash:` or a Drive path.
pub fn list(path: &str, hidden: bool) -> Result<Value> {
    let keep = |e: &Value| hidden || !e["hidden"].as_bool().unwrap_or(false);
    match path {
        "recent:" => {
            let entries: Vec<Value> = recents::recents(500).into_iter().filter(keep).collect();
            Ok(json!({ "path": path, "entries": entries, "free": 0, "total": 0, "writable": false }))
        }
        "trash:" => {
            let entries: Vec<Value> = trash::list().into_iter().filter(keep).collect();
            let (free, total) = sys::space(&trash::home_trash());
            Ok(json!({ "path": path, "entries": entries, "free": free, "total": total, "writable": false }))
        }
        p if crate::drive::is_drive(p) => crate::drive::list(p, hidden),
        _ => list_dir(Path::new(path), hidden),
    }
}

fn list_dir(dir: &Path, hidden: bool) -> Result<Value> {
    if !dir.is_absolute() {
        return Err(anyhow!("not an absolute path: {}", dir.display()));
    }
    let read = std::fs::read_dir(dir).map_err(|e| sys::io_err(e, dir))?;
    let mut entries = Vec::new();
    for item in read.flatten() {
        let name = item.file_name();
        // Non UTF-8 names cannot cross the JSON wire.
        let Some(name) = name.to_str() else { continue };
        if !hidden && name.starts_with('.') {
            continue;
        }
        if let Some(e) = entry(&dir.join(name), true) {
            entries.push(e);
        }
    }
    let (free, total) = sys::space(dir);
    Ok(json!({
        "path": dir.to_string_lossy(),
        "entries": entries,
        "free": free,
        "total": total,
        "writable": sys::writable(dir),
    }))
}

/// The `stat` reply: Entry plus ownership, mode and all timestamps.
pub fn stat(path: &Path) -> Result<Value> {
    let link_meta = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
    let meta = std::fs::metadata(path).unwrap_or_else(|_| link_meta.clone());
    let mut value =
        entry(path, true).ok_or_else(|| anyhow!("{} has a name that is not UTF-8", path.display()))?;
    let target = if link_meta.file_type().is_symlink() {
        std::fs::read_link(path).map(|t| t.to_string_lossy().into_owned()).unwrap_or_default()
    } else {
        String::new()
    };
    let map = value.as_object_mut().expect("entries are objects");
    map.insert("mode".into(), mode_string(meta.mode()).into());
    map.insert("owner".into(), user_name(meta.uid()).into());
    map.insert("group".into(), group_name(meta.gid()).into());
    map.insert("atime".into(), meta.atime().into());
    map.insert("ctime".into(), meta.ctime().into());
    map.insert("btime".into(), birth_time(path).into());
    map.insert("target".into(), target.into());
    Ok(value)
}

/// Path completion for what the user typed: folders first, then files,
/// whose names start with the last component (any case).
pub fn complete(prefix: &str) -> Result<Value> {
    // Plain string work: Path would drop a trailing "." the user typed.
    let home = home().to_string_lossy().into_owned();
    let expanded = if prefix == "~" {
        // "~" completes inside home, like "~/".
        format!("{home}/")
    } else if let Some(rest) = prefix.strip_prefix("~/") {
        format!("{home}/{rest}")
    } else if prefix.starts_with('/') {
        prefix.to_owned()
    } else {
        format!("{home}/{prefix}")
    };
    let cut = expanded.rfind('/').unwrap_or(0);
    let dir = PathBuf::from(if cut == 0 { "/" } else { &expanded[..cut] });
    let partial = expanded[cut + 1..].to_owned();
    let partial_lower = partial.to_lowercase();
    let mut dirs = Vec::new();
    let mut files = Vec::new();
    if let Ok(read) = std::fs::read_dir(&dir) {
        for item in read.flatten() {
            let Some(name) = item.file_name().to_str().map(str::to_owned) else { continue };
            if name.starts_with('.') && !partial.starts_with('.') {
                continue;
            }
            if !name.to_lowercase().starts_with(&partial_lower) {
                continue;
            }
            let path = dir.join(&name);
            let is_dir = path.is_dir();
            if is_dir { dirs.push((name, path)) } else { files.push((name, path)) }
        }
    }
    dirs.sort_by_key(|(name, _)| name.to_lowercase());
    files.sort_by_key(|(name, _)| name.to_lowercase());
    let matches: Vec<Value> =
        dirs.into_iter().chain(files).take(50).filter_map(|(_, path)| entry(&path, false)).collect();
    Ok(json!({ "dir": dir.to_string_lossy(), "matches": matches }))
}

mod du;
pub use du::*;

mod mode;
pub use mode::*;
