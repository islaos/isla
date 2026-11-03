//! `list` on a Drive path: one level of `rclone lsjson` as Entries, with
//! the backups' destinations and their `Older versions` folders marked.

use anyhow::Result;
use serde_json::{Value, json};

use super::super::config::{self, Backup};
use super::super::path::DrivePath;
use super::super::rclone;
use crate::entry::{kind_of, mime_of};

/// The folder beside backup destinations that holds replaced files.
pub const OLDER_VERSIONS: &str = "Older versions";

/// The `list` reply for a Drive path.
pub fn list(path: &str, hidden: bool) -> Result<Value> {
    let dir = DrivePath::parse(path)?;
    let text = rclone::output(&["lsjson", &dir.target()])?;
    let items: Vec<Value> = serde_json::from_str(&text)?;
    let config = config::load();
    let mut entries = entries(&dir, &items, hidden);
    annotate(&mut entries, &dir, &config.backups);
    let (free, total) = super::about::space(&dir.remote);
    Ok(json!({
        "path": dir.to_string(), "entries": entries, "free": free, "total": total, "writable": true,
        "drive": { "remote": dir.remote, "label": config.label(&dir.remote) },
    }))
}

/// Entries for lsjson's items in `dir`.
pub(super) fn entries(dir: &DrivePath, items: &[Value], hidden: bool) -> Vec<Value> {
    items
        .iter()
        .filter_map(|item| {
            let name = item["Name"].as_str().filter(|n| !n.is_empty() && !n.contains('/'))?;
            (hidden || !name.starts_with('.')).then(|| entry(dir, name, item))
        })
        .collect()
}

fn entry(dir: &DrivePath, name: &str, item: &Value) -> Value {
    let is_dir = item["IsDir"].as_bool().unwrap_or(false);
    let mime = match item["MimeType"].as_str() {
        _ if is_dir => "inode/directory".to_owned(),
        Some(mime) if !mime.is_empty() => mime.to_owned(),
        _ => mime_of(name, false),
    };
    // Folders and Google's own documents report -1.
    let size = item["Size"].as_i64().filter(|size| *size > 0 && !is_dir).unwrap_or(0);
    let mtime = item["ModTime"]
        .as_str()
        .and_then(|time| chrono::DateTime::parse_from_rfc3339(time).ok())
        .map_or(0, |time| time.timestamp());
    json!({
        "name": name, "path": dir.join(name).to_string(), "parent": dir.to_string(), "dir": is_dir,
        "size": size, "mtime": mtime, "kind": kind_of(name, &mime, is_dir, false), "mime": mime,
        "hidden": name.starts_with('.'), "link": false, "items": -1, "thumb": "",
    })
}

/// Marks the folders in `dir` that are a backup's destination, and the
/// `Older versions` folder beside destinations.
pub(super) fn annotate(entries: &mut [Value], dir: &DrivePath, backups: &[Backup]) {
    let ours: Vec<(DrivePath, &Backup)> = backups
        .iter()
        .filter(|b| b.remote == dir.remote)
        .map(|b| (DrivePath::new(&b.remote, &b.dest), b))
        .collect();
    for entry in entries.iter_mut().filter(|e| e["dir"] == true) {
        let name = entry["name"].as_str().unwrap_or_default().to_owned();
        let path = dir.join(&name);
        if let Some((_, backup)) = ours.iter().find(|(dest, _)| *dest == path) {
            entry["backup"] = json!({ "id": backup.id, "source": backup.source, "mode": backup.mode });
        }
        if name == OLDER_VERSIONS && ours.iter().any(|(dest, _)| dest.parent() == *dir) {
            entry["olderVersions"] = true.into();
        }
    }
}
