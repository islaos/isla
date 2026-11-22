//! `workshopLibrary`: the Steam libraries libraryfolders.vdf lists, their
//! state, and every downloaded Wallpaper Engine item with whether it is a
//! playable video (at most 2000), in the order the picker shows them; and
//! what to watch so the listing is taken again only when it may change.

mod fd;
mod item;
mod project;
pub(crate) mod roots;
pub mod targets;
pub(crate) mod vdf;

#[cfg(test)]
mod fuzz;
#[cfg(test)]
mod tests;

use std::hash::{Hash, Hasher};
use std::path::Path;

use serde_json::{Value, json};

use super::text;
use crate::sandbox;

const MAX_ITEMS: usize = 2000;

/// The reply for the Steam root `root` (None: no Steam to read). Items
/// come sorted (playable first, then by title) with `search`, the words
/// the picker's search matches, lower case; `stamp` changes whenever any
/// item does, so the island compares one string, not the list.
pub fn list(root: Option<&Path>) -> Value {
    let Some(libraries) = root.and_then(roots::libraries) else {
        return json!({ "steam": false, "installed": false, "libraries": [], "items": [],
                       "truncated": false, "stamp": "" });
    };
    let installed = libraries.iter().any(|library| library.we);
    let mut shown = Vec::new();
    let mut items = Vec::new();
    let mut truncated = false;
    for library in &libraries {
        let state = state(Path::new(&library.path));
        shown.push(json!({ "path": library.path, "state": state, "we": library.we }));
        if state != "ok" {
            continue;
        }
        let content =
            format!("{}/steamapps/workshop/content/{}", library.path.trim_end_matches('/'), roots::APPID);
        let Ok(fd) = fd::open_dir(Path::new(&content)) else { continue };
        let place = item::Place { content: &fd, content_path: &content, library: &library.path };
        truncated |= scan(&place, &mut items);
    }
    let items = arrange(items);
    let stamp = stamp(&items);
    json!({ "steam": true, "installed": installed, "libraries": shown, "items": items,
            "truncated": truncated, "stamp": stamp })
}

/// One entry per id (Steam may hold an item in two libraries: the playable
/// copy wins, else the first), playable first, each part by title (case
/// folded, then as is; ties in library and id order), each with its
/// `search` words.
fn arrange(items: Vec<Value>) -> Vec<Value> {
    let playable = |item: &Value| item["playable"].as_bool().unwrap_or(false);
    let mut at = std::collections::HashMap::new();
    let mut items = items.into_iter().fold(Vec::new(), |mut out: Vec<Value>, item| {
        let id = item["id"].as_str().unwrap_or("").to_string();
        match at.get(&id) {
            Some(&i) if !playable(&out[i]) && playable(&item) => out[i] = item,
            Some(_) => {}
            None => {
                at.insert(id, out.len());
                out.push(item);
            }
        }
        out
    });
    let key = |item: &Value| {
        let title = item["title"].as_str().unwrap_or("");
        (!item["playable"].as_bool().unwrap_or(false), title.to_lowercase(), title.to_string())
    };
    items.sort_by_cached_key(key);
    for item in &mut items {
        let mut words = vec![item["title"].as_str().unwrap_or(""), item["type"].as_str().unwrap_or("")];
        words.extend(item["tags"].as_array().into_iter().flatten().filter_map(Value::as_str));
        item["search"] = Value::String(words.join(" ").to_lowercase());
    }
    items
}

/// A hash of the whole list, as 16 hex digits.
fn stamp(items: &[Value]) -> String {
    let mut hasher = std::collections::hash_map::DefaultHasher::new();
    Value::Array(items.to_vec()).to_string().hash(&mut hasher);
    format!("{:016x}", hasher.finish())
}

/// `ok`, `unmounted` (the path does not exist) or `unreadable` (it cannot
/// be read, or lies outside the sandbox when in one).
pub(crate) fn state(path: &Path) -> &'static str {
    if !sandbox::path_allowed(path) {
        return "unreadable";
    }
    match std::fs::metadata(path) {
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => "unmounted",
        Ok(meta) if meta.is_dir() && std::fs::read_dir(path).is_ok() => "ok",
        _ => "unreadable",
    }
}

/// Adds the content dir's items (directories, or symlinks to report as
/// `link`, named by a valid id) in id order; true when the cap cut it.
fn scan(place: &item::Place, items: &mut Vec<Value>) -> bool {
    let Ok(entries) = std::fs::read_dir(place.content_path) else { return false };
    let mut ids: Vec<String> = entries
        .flatten()
        .filter(|entry| entry.file_type().is_ok_and(|kind| kind.is_dir() || kind.is_symlink()))
        .filter_map(|entry| entry.file_name().into_string().ok())
        .filter(|id| text::valid_id(id))
        .collect();
    ids.sort_by(|a, b| a.len().cmp(&b.len()).then_with(|| a.cmp(b)));
    for id in ids {
        if items.len() >= MAX_ITEMS {
            return true;
        }
        items.push(item::entry(place, &id));
    }
    false
}
