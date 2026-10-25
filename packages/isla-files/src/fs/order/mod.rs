//! Listing order (PROTOCOL.md, "Order"): sorts Entries and keeps listings' keys for `sort`.

mod kept;
mod natural;
#[cfg(test)]
mod tests;

use std::cmp::Ordering;
use std::sync::{LazyLock, Mutex};

use anyhow::{Result, anyhow, bail};
use kept::Kept;
use natural::{Collation, Name};
use serde_json::{Map, Value, json};

/// Listings whose keys are kept for `sort`; older ones are dropped.
const KEPT: usize = 8;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Key {
    Name,
    Modified,
    Size,
    Kind,
    /// Newest first, then by name: the picker tray's.
    Newest,
}

/// A `sort` argument: `{"key", "desc", "folders"}`.
#[derive(Clone, Copy, Debug)]
pub struct Spec {
    key: Key,
    desc: bool,
    folders_first: bool,
}

impl Spec {
    pub fn parse(value: &Value) -> Result<Spec> {
        let obj = value.as_object().ok_or_else(|| anyhow!("`sort` must be an object"))?;
        let word =
            |k: &str, default: &'static str| obj.get(k).and_then(Value::as_str).unwrap_or(default).to_owned();
        let key = match word("key", "name").as_str() {
            "name" => Key::Name,
            "modified" => Key::Modified,
            "size" => Key::Size,
            "kind" => Key::Kind,
            "newest" => Key::Newest,
            other => bail!("unknown sort key `{other}`"),
        };
        let folders_first = match word("folders", "first").as_str() {
            "first" => true,
            "last" => false,
            other => bail!("unknown `folders` `{other}`"),
        };
        Ok(Spec { key, desc: obj.get("desc").and_then(Value::as_bool).unwrap_or(false), folders_first })
    }
}

/// What the order of one Entry depends on.
struct Row {
    dir: bool,
    time: i64,
    size: i64,
    kind: String,
    name: Name,
}

impl Row {
    fn of(entry: &Value) -> Row {
        let int = |k: &str| entry[k].as_i64().unwrap_or(0);
        let dir = entry["dir"].as_bool().unwrap_or(false);
        // Trash items by deletion, recent files by last use.
        let time = [int("deleted"), int("used"), int("mtime")].into_iter().find(|&t| t != 0).unwrap_or(0);
        Row {
            dir,
            time,
            size: if dir { int("items") } else { int("size") },
            kind: entry["kind"].as_str().unwrap_or("").to_owned(),
            name: Name::new(entry["name"].as_str().unwrap_or("")),
        }
    }
}

/// Folders on their side whatever the direction; then the key, the name
/// breaking ties, and the direction over both. `newest` is newest first,
/// then by name, whatever `desc`. A total order: distinct names never tie.
fn compare(spec: Spec, a: &Row, b: &Row, collation: &Collation) -> Ordering {
    if a.dir != b.dir {
        return if a.dir == spec.folders_first { Ordering::Less } else { Ordering::Greater };
    }
    let by_name = || natural::compare(&a.name, &b.name, collation);
    let d = match spec.key {
        Key::Newest => return b.time.cmp(&a.time).then_with(by_name),
        Key::Name => by_name(),
        Key::Modified => a.time.cmp(&b.time).then_with(by_name),
        Key::Size => a.size.cmp(&b.size).then_with(by_name),
        Key::Kind => a.kind.cmp(&b.kind).then_with(by_name),
    };
    if spec.desc { d.reverse() } else { d }
}

/// The indices of `rows` in `spec` order.
fn order_by(rows: &[Row], spec: Spec, collation: &Collation) -> Vec<usize> {
    let mut at: Vec<usize> = (0..rows.len()).collect();
    at.sort_by(|&a, &b| compare(spec, &rows[a], &rows[b], collation));
    at
}

fn order(rows: &[Row], spec: Spec) -> Vec<usize> {
    order_by(rows, spec, &natural::SESSION)
}

/// `entries` in `spec` order, with their rows in that order.
fn sorted(entries: Vec<Value>, spec: Spec) -> (Vec<Value>, Vec<Row>) {
    let rows: Vec<Row> = entries.iter().map(Row::of).collect();
    let at = order(&rows, spec);
    let mut slots: Vec<Option<(Value, Row)>> = entries.into_iter().zip(rows).map(Some).collect();
    at.iter().filter_map(|&i| slots[i].take()).unzip()
}

/// Sorts `entries` in place by `spec`.
pub fn sort(entries: &mut Vec<Value>, spec: Spec) {
    *entries = sorted(std::mem::take(entries), spec).0;
}

static LISTINGS: LazyLock<Mutex<Kept<Vec<Row>>>> =
    LazyLock::new(|| Mutex::new(Kept::new(kept::epoch(), KEPT)));

/// Sorts a `list` reply's `entries` by `spec`. With `keep`, keeps their
/// keys in place of the requester's previous listing `replaces`, and adds
/// `listing`, the id a later `sort` names.
pub fn listing(mut reply: Map<String, Value>, spec: Spec, keep: bool, replaces: Option<&str>) -> Value {
    let entries = match reply.remove("entries") {
        Some(Value::Array(entries)) => entries,
        _ => Vec::new(),
    };
    let (entries, rows) = sorted(entries, spec);
    if keep {
        let id = LISTINGS.lock().unwrap_or_else(|e| e.into_inner()).add(rows, replaces);
        reply.insert("listing".into(), id.into());
    }
    reply.insert("entries".into(), entries.into());
    Value::Object(reply)
}

/// The `sort` reply: the kept listing's entries, as its `list` reply had
/// them, in `spec` order, as indices.
pub fn resort(listing: &str, spec: Spec) -> Result<Value> {
    let rows = LISTINGS
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .get(listing)
        .ok_or_else(|| anyhow!("listing {listing} is no longer kept"))?;
    Ok(json!({ "order": order(&rows, spec) }))
}
