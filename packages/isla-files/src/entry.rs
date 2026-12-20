//! The Entry every command reports for a file (PROTOCOL.md, "Entry").

use std::fs::Metadata;
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};

use serde_json::{Value, json};

/// Directories report how many entries they hold, up to this.
const ITEMS_CAP: usize = 9999;

pub fn home() -> PathBuf {
    std::env::var_os("HOME").map(PathBuf::from).unwrap_or_else(|| PathBuf::from("/"))
}

/// `path` with the home directory shortened to `~`.
pub fn tilde(path: &Path) -> String {
    let home = home();
    match path.strip_prefix(&home) {
        Ok(rest) if rest.as_os_str().is_empty() => "~".into(),
        Ok(rest) => format!("~/{}", rest.display()),
        Err(_) => path.display().to_string(),
    }
}

/// The Entry for `path`, following a symlink to its target (a dangling
/// link reports the link itself). `None` if it does not exist or its name
/// is not UTF-8.
pub fn entry(path: &Path, count_items: bool) -> Option<Value> {
    let link_meta = std::fs::symlink_metadata(path).ok()?;
    let link = link_meta.file_type().is_symlink();
    let meta = if link { std::fs::metadata(path).unwrap_or(link_meta) } else { link_meta };
    entry_from(path, &meta, link, count_items)
}

/// The Entry for `path` from metadata already at hand (`meta` describes the
/// target when `link` is set).
pub fn entry_from(path: &Path, meta: &Metadata, link: bool, count_items: bool) -> Option<Value> {
    let name = match path.file_name() {
        Some(name) => name.to_str()?.to_owned(),
        None => path.to_str()?.to_owned(),
    };
    let parent = path.parent().and_then(Path::to_str).unwrap_or("").to_owned();
    let dir = meta.is_dir();
    let executable = !dir && meta.permissions().mode() & 0o111 != 0;
    let mime = mime_of(&name, dir);
    let kind = kind_of(&name, &mime, dir, executable);
    let items = if dir && count_items { count_entries(path) } else { -1 };
    let mtime = meta.mtime();
    let thumb = if matches!(kind, "image" | "video" | "pdf") {
        crate::thumbs::cached(path, mtime).unwrap_or_default()
    } else {
        String::new()
    };
    Some(json!({
        "name": name,
        "path": path.to_str()?,
        "parent": parent,
        "dir": dir,
        "size": if dir { 0 } else { meta.len() },
        "mtime": mtime,
        "kind": kind,
        "mime": mime,
        "hidden": name.starts_with('.'),
        "link": link,
        "items": items,
        "thumb": thumb,
    }))
}

fn count_entries(path: &Path) -> i64 {
    match std::fs::read_dir(path) {
        Ok(entries) => entries.take(ITEMS_CAP).count() as i64,
        Err(_) => -1,
    }
}

#[cfg(test)]
mod tests;

mod kind;
pub use kind::*;
