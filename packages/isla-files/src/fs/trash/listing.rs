//! Reading every trash: its items, their count, the `trash:` listing, the
//! directories to watch and the leftovers removed by emptying.

use std::path::PathBuf;

use serde_json::Value;

use super::dirs::trash_dirs;
use super::restore::origin;

/// Every item directly in a trash `files/` directory.
pub fn items() -> Vec<PathBuf> {
    let mut out = Vec::new();
    for trash in trash_dirs() {
        if let Ok(dir) = std::fs::read_dir(trash.join("files")) {
            out.extend(dir.flatten().map(|e| e.path()));
        }
    }
    out
}

pub fn count() -> usize {
    trash_dirs()
        .iter()
        .filter_map(|trash| std::fs::read_dir(trash.join("files")).ok())
        .map(|dir| dir.count())
        .sum()
}

/// The `trash:` listing: Entries named after the original file, with
/// `origin` and `deleted`.
pub fn list() -> Vec<Value> {
    items()
        .into_iter()
        .filter_map(|item| {
            let mut entry = crate::entry::entry(&item, true)?;
            let (origin, deleted) = origin(&item).unwrap_or_default();
            let map = entry.as_object_mut()?;
            if let Some(name) = origin.file_name().and_then(|n| n.to_str()) {
                map.insert("name".into(), name.into());
                map.insert("hidden".into(), name.starts_with('.').into());
            }
            map.insert("origin".into(), origin.to_string_lossy().into_owned().into());
            map.insert("deleted".into(), deleted.into());
            Some(entry)
        })
        .collect()
}

/// The `files/` directories to watch for `trash:` changes.
pub fn watch_dirs() -> Vec<PathBuf> {
    trash_dirs().into_iter().map(|t| t.join("files")).collect()
}

/// Info files and size caches of every trash, removed by emptying it.
pub fn leftovers() -> Vec<PathBuf> {
    let mut out = Vec::new();
    for trash in trash_dirs() {
        if let Ok(dir) = std::fs::read_dir(trash.join("info")) {
            out.extend(dir.flatten().map(|e| e.path()));
        }
        out.push(trash.join("directorysizes"));
    }
    out
}
