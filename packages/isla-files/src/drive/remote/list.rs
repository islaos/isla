//! `list` on a Drive path: one level of `rclone lsjson`, kept by the
//! listing cache, as Entries with the backups' destinations, their
//! `Older versions` folders and the account's packed repository marked
//! when answering (never kept).

use anyhow::Result;
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};

use super::super::config::{self, Backup, Mode};
use super::super::path::DrivePath;
use super::super::rclone::Failure;
use super::super::restic::REPOSITORY_DIR;
use super::cache;
use crate::entry::{kind_of, mime_of};

/// The folder beside backup destinations that holds replaced files.
pub const OLDER_VERSIONS: &str = "Older versions";

/// One item of a Drive folder as read and kept: what an Entry is built
/// from.
#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
pub struct Item {
    pub name: String,
    pub dir: bool,
    pub size: i64,
    pub mtime: i64,
    pub mime: String,
}

/// The `list` reply for a Drive path: the kept copy (with `cached`, the
/// time it was read) when there is one, else rclone's answer.
pub fn list(path: &str, hidden: bool) -> Result<Value> {
    let dir = DrivePath::parse(path)?;
    let listed = cache::global().list(&dir)?;
    let config = config::load();
    let mut entries = entries(&dir, &listed.items, hidden);
    annotate(&mut entries, &dir, &config.backups);
    mark_packed(&mut entries, &dir, &has_config);
    let (free, total) = super::about::space(&dir.remote);
    let mut reply = json!({
        "path": dir.to_string(), "entries": entries, "free": free, "total": total, "writable": true,
        "drive": { "remote": dir.remote, "label": config.label(&dir.remote) },
    });
    if let Some(read) = listed.cached {
        reply["cached"] = read.into();
    }
    Ok(reply)
}

/// The folder's items, read now with `rclone lsjson`.
pub(super) fn read(dir: &DrivePath) -> Result<Vec<Item>, Failure> {
    let text = super::super::rclone::output(&["lsjson", &dir.target()])?;
    parse(&text)
}

/// One path as `rclone lsjson --stat` reads it now (a folder, or a file
/// with its size, 0 when Drive does not say).
pub fn stat(path: &DrivePath) -> Result<Item, Failure> {
    let text = super::super::rclone::output(&["lsjson", "--stat", &path.target()])?;
    let value: Value =
        serde_json::from_str(&text).map_err(|e| Failure::Error(format!("bad lsjson answer: {e}")))?;
    Ok(item(path.name(), &value))
}

/// The items of `rclone lsjson` output.
pub(super) fn parse(text: &str) -> Result<Vec<Item>, Failure> {
    let values: Vec<Value> =
        serde_json::from_str(text).map_err(|e| Failure::Error(format!("bad lsjson answer: {e}")))?;
    Ok(items(&values))
}

/// Items for lsjson's objects, less those without a plain name.
pub(super) fn items(values: &[Value]) -> Vec<Item> {
    values
        .iter()
        .filter_map(|value| {
            let name = value["Name"].as_str().filter(|n| !n.is_empty() && !n.contains('/'))?;
            Some(item(name, value))
        })
        .collect()
}

fn item(name: &str, value: &Value) -> Item {
    let dir = value["IsDir"].as_bool().unwrap_or(false);
    let mime = match value["MimeType"].as_str() {
        _ if dir => "inode/directory".to_owned(),
        Some(mime) if !mime.is_empty() => mime.to_owned(),
        _ => mime_of(name, false),
    };
    // Folders and Google's own documents report -1.
    let size = value["Size"].as_i64().filter(|size| *size > 0 && !dir).unwrap_or(0);
    let mtime = value["ModTime"]
        .as_str()
        .and_then(|time| chrono::DateTime::parse_from_rfc3339(time).ok())
        .map_or(0, |time| time.timestamp());
    Item { name: name.to_owned(), dir, size, mtime, mime }
}

/// Entries for the items of `dir`.
pub(super) fn entries(dir: &DrivePath, items: &[Item], hidden: bool) -> Vec<Value> {
    items.iter().filter(|item| hidden || !item.name.starts_with('.')).map(|item| entry(dir, item)).collect()
}

fn entry(dir: &DrivePath, item: &Item) -> Value {
    let name = &item.name;
    json!({
        "name": name, "path": dir.join(name).to_string(), "parent": dir.to_string(), "dir": item.dir,
        "size": item.size, "mtime": item.mtime, "kind": kind_of(name, &item.mime, item.dir, false),
        "mime": item.mime, "hidden": name.starts_with('.'), "link": false, "items": -1, "thumb": "",
    })
}

/// Marks the folders in `dir` that are a Copy or Mirror's destination,
/// and the `Older versions` folder beside destinations.
pub(super) fn annotate(entries: &mut [Value], dir: &DrivePath, backups: &[Backup]) {
    let ours: Vec<(DrivePath, &Backup)> = backups
        .iter()
        .filter(|b| b.remote == dir.remote && b.mode != Mode::Packed)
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

/// Marks `Backup/Packed` in `dir` as the account's packed repository
/// (`"packed": true`) when `holds_config` finds restic's `config` in it.
pub(super) fn mark_packed(entries: &mut [Value], dir: &DrivePath, holds_config: &dyn Fn(&DrivePath) -> bool) {
    let repository = DrivePath::new(&dir.remote, REPOSITORY_DIR);
    if repository.parent() != *dir {
        return;
    }
    let name = repository.name();
    let found = entries.iter_mut().find(|e| e["dir"] == true && e["name"] == name);
    if let Some(entry) = found
        && holds_config(&repository)
    {
        entry["packed"] = true.into();
    }
}

/// Whether the repository folder holds restic's `config`: from its kept
/// listing, else one `lsjson` (only ever while listing its parent).
fn has_config(repository: &DrivePath) -> bool {
    let items = cache::kept(repository).or_else(|| read(repository).ok());
    items.is_some_and(|items| items.iter().any(|item| item.name == "config" && !item.dir))
}
