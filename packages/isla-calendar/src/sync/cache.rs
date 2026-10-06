//! One account's cache: calendars, the events of the synced window, sync
//! tokens and series rules; kept in `$XDG_CACHE_HOME/isla/calendar/<id>.json`
//! so the island has data before (or without) the network.

use std::collections::HashMap;
use std::path::PathBuf;

use serde::{Deserialize, Serialize};
use serde_json::{Value, json};

use crate::model::{Calendar, Event};

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", default)]
pub struct AccountCache {
    pub calendars: Vec<Calendar>,
    /// Sorted by start.
    pub events: Vec<Event>,
    /// Per calendar id, the `nextSyncToken` of its last listing.
    pub sync_tokens: HashMap<String, String>,
    /// Per series id, the master's `recurrence`.
    pub masters: HashMap<String, Vec<String>>,
    /// Last good sync, Unix ms; 0 if never.
    pub synced_at: i64,
    /// The window the events cover.
    pub from: i64,
    pub to: i64,
}

impl AccountCache {
    /// The events overlapping `[from, to)`.
    pub fn between(&self, from: i64, to: i64) -> impl Iterator<Item = &Event> {
        // A zero length event at `from` counts too.
        self.events.iter().filter(move |e| (e.end > from || e.start == from) && e.start < to)
    }

    /// The `snapshot` event's fields.
    pub fn snapshot(&self, account: &str) -> Value {
        json!({ "account": account, "from": self.from, "to": self.to, "events": self.events })
    }

    pub fn sort(&mut self) {
        self.events.sort_by(|a, b| (a.start, !a.all_day, &a.id).cmp(&(b.start, !b.all_day, &b.id)));
    }
}

fn dir() -> PathBuf {
    let base = std::env::var_os("XDG_CACHE_HOME")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from(std::env::var_os("HOME").unwrap_or_default()).join(".cache"));
    base.join("isla/calendar")
}

fn file(account: &str) -> PathBuf {
    dir().join(format!("{}.json", account.replace('/', "_")))
}

pub fn load(account: &str) -> Option<AccountCache> {
    let text = std::fs::read_to_string(file(account)).ok()?;
    serde_json::from_str(&text).map_err(|error| eprintln!("isla-calendar: cache of {account}: {error}")).ok()
}

/// Writes through a temporary file, so a crash never leaves half a cache.
pub fn save(account: &str, cache: &AccountCache) {
    let path = file(account);
    let tmp = path.with_extension("json.tmp");
    let write = std::fs::create_dir_all(dir())
        .and_then(|()| std::fs::write(&tmp, serde_json::to_vec(cache).unwrap_or_default()))
        .and_then(|()| std::fs::rename(&tmp, &path));
    if let Err(error) = write {
        eprintln!("isla-calendar: writing {}: {error}", path.display());
    }
}

pub fn remove(account: &str) {
    let _ = std::fs::remove_file(file(account));
}
