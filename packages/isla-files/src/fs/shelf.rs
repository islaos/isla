//! The shelf: files collected from anywhere, kept in
//! `$XDG_STATE_HOME/isla/shelf.json` across restarts.

use std::path::{Path, PathBuf};
use std::sync::Mutex;

use anyhow::Result;
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};

use super::sys;

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Item {
    pub path: String,
    pub added: i64,
}

/// Serializes every read-modify-write of the shelf file.
static SHELF: Mutex<()> = Mutex::new(());

pub fn shelf_file() -> PathBuf {
    sys::state_home().join("isla/shelf.json")
}

/// The stored items whose files still exist (a damaged file reads empty).
pub fn load(file: &Path) -> Vec<Item> {
    let items: Vec<Item> =
        std::fs::read(file).ok().and_then(|bytes| serde_json::from_slice(&bytes).ok()).unwrap_or_default();
    items.into_iter().filter(|item| std::fs::symlink_metadata(&item.path).is_ok()).collect()
}

pub fn save(file: &Path, items: &[Item]) -> Result<()> {
    let bytes = serde_json::to_vec_pretty(items)?;
    super::recents::write_atomic(file, &bytes, 0o600)
}

/// Applies `change` to the shelf in `file` and stores the result.
pub fn update(file: &Path, change: impl FnOnce(&mut Vec<Item>)) -> Result<Vec<Item>> {
    let _guard = sys::lock(&SHELF);
    let mut items = load(file);
    let before = items.clone();
    change(&mut items);
    if items != before || std::fs::metadata(file).is_err() {
        save(file, &items)?;
    }
    Ok(items)
}

pub fn add(items: &mut Vec<Item>, paths: &[String], now: i64) {
    for path in paths {
        if !items.iter().any(|i| &i.path == path) && std::fs::symlink_metadata(path).is_ok() {
            items.push(Item { path: path.clone(), added: now });
        }
    }
}

pub fn remove(items: &mut Vec<Item>, paths: &[String]) {
    items.retain(|i| !paths.contains(&i.path));
}

/// The items as the protocol reports them: Entry plus `from`.
pub fn report(items: &[Item]) -> Value {
    let list: Vec<Value> = items
        .iter()
        .filter_map(|item| {
            let path = Path::new(&item.path);
            let mut entry = crate::entry::entry(path, true)?;
            let from = crate::entry::tilde(path.parent().unwrap_or(Path::new("/")));
            entry.as_object_mut()?.insert("from".into(), from.into());
            Some(entry)
        })
        .collect();
    json!({ "items": list })
}

/// The `shelf` reply.
pub fn current() -> Value {
    let _guard = sys::lock(&SHELF);
    report(&load(&shelf_file()))
}

/// Applies `change` to the stored shelf, announces it with
/// `shelfChanged` and returns the reply.
pub fn change(change: impl FnOnce(&mut Vec<Item>)) -> Result<Value> {
    let items = update(&shelf_file(), change)?;
    let report = report(&items);
    crate::proto::event("shelfChanged", report.clone());
    Ok(report)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn persists_in_order_and_drops_missing() {
        let dir = tempfile::tempdir().unwrap();
        let file = dir.path().join("state/isla/shelf.json");
        let a = dir.path().join("a.txt");
        let b = dir.path().join("b.png");
        std::fs::write(&a, "a").unwrap();
        std::fs::write(&b, "b").unwrap();
        let (a, b) = (a.to_string_lossy().into_owned(), b.to_string_lossy().into_owned());
        let missing = dir.path().join("nope").to_string_lossy().into_owned();

        let items =
            update(&file, |items| add(items, &[b.clone(), a.clone(), b.clone(), missing.clone()], 10))
                .unwrap();
        assert_eq!(items.iter().map(|i| i.path.as_str()).collect::<Vec<_>>(), vec![b.as_str(), a.as_str()]);
        assert_eq!(load(&file), items);

        std::fs::remove_file(&b).unwrap();
        assert_eq!(load(&file).len(), 1);
        let report = report(&load(&file));
        assert_eq!(report["items"][0]["path"], a.as_str());
        assert!(report["items"][0]["from"].as_str().is_some());

        let items = update(&file, |items| remove(items, std::slice::from_ref(&a))).unwrap();
        assert!(items.is_empty());
        assert!(load(&file).is_empty());
        std::fs::write(&file, "not json").unwrap();
        assert!(load(&file).is_empty());
    }
}
