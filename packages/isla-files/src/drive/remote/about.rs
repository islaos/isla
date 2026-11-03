//! The accounts as places: their storage (`rclone about --json`) from a
//! cache that never waits for the network, asked again in the background
//! when older than 10 minutes and after runs, copies and connects.

use std::collections::HashMap;
use std::sync::{LazyLock, Mutex};
use std::time::{Duration, Instant};

use serde_json::{Value, json};

use super::super::config;
use super::super::rclone::{self, Failure};
use crate::fs::sys::lock;

/// Answers older than this are asked again.
const FRESH: Duration = Duration::from_secs(10 * 60);

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Usage {
    pub state: &'static str,
    pub used: u64,
    pub other: u64,
    pub free: u64,
    pub total: u64,
    asked: Option<Instant>,
    busy: bool,
}

impl Default for Usage {
    fn default() -> Usage {
        Usage { state: "unknown", used: 0, other: 0, free: 0, total: 0, asked: None, busy: false }
    }
}

static CACHE: LazyLock<Mutex<HashMap<String, Usage>>> = LazyLock::new(Default::default);
/// The `finished` of each backup's last run, to see runs end.
static FINISHED: LazyLock<Mutex<HashMap<String, i64>>> = LazyLock::new(Default::default);

/// The account's usage as cached; starts asking when stale.
fn cached(remote: &str) -> Usage {
    let mut cache = lock(&CACHE);
    let usage = cache.entry(remote.to_owned()).or_default();
    if !usage.busy && usage.asked.is_none_or(|at| at.elapsed() >= FRESH) {
        usage.busy = true;
        let remote = remote.to_owned();
        std::thread::spawn(move || ask(&remote));
    }
    usage.clone()
}

/// Asks for the account's usage again (unless already asking).
pub fn refresh(remote: &str) {
    let mut cache = lock(&CACHE);
    let usage = cache.entry(remote.to_owned()).or_default();
    if !usage.busy {
        usage.busy = true;
        let remote = remote.to_owned();
        std::thread::spawn(move || ask(&remote));
    }
}

/// Asks every account, at start.
pub fn refresh_all() {
    std::thread::spawn(|| super::accounts().iter().for_each(|remote| refresh(remote)));
}

/// The usage an `about --json` answer (or its failure) leaves.
pub(super) fn usage_from(old: &Usage, answer: Result<String, Failure>) -> Usage {
    let mut usage = Usage { asked: Some(Instant::now()), busy: false, ..old.clone() };
    match answer.map(|text| serde_json::from_str::<Value>(&text)) {
        Ok(Ok(about)) => {
            let n = |key: &str| about[key].as_u64().unwrap_or(0);
            usage = Usage {
                state: "ok",
                used: n("used"),
                other: n("other"),
                free: n("free"),
                total: n("total"),
                ..usage
            };
        }
        Err(Failure::SignedOut) => usage.state = "signedOut",
        Err(Failure::Offline) => usage.state = "offline",
        _ => usage.state = "unknown",
    }
    usage
}

fn ask(remote: &str) {
    let answer = rclone::output(&["about", &format!("{remote}:"), "--json"]);
    {
        let mut cache = lock(&CACHE);
        let old = cache.get(remote).cloned().unwrap_or_default();
        cache.insert(remote.to_owned(), usage_from(&old, answer));
    }
    crate::fs::watch::places_changed();
}

/// The account's free and total bytes, as cached.
pub(super) fn space(remote: &str) -> (u64, u64) {
    lock(&CACHE).get(remote).map_or((0, 0), |usage| (usage.free, usage.total))
}

/// The place of one account.
pub(super) fn place(remote: &str, label: &str, usage: &Usage) -> Value {
    json!({
        "name": label, "path": format!("drive:{remote}"), "icon": "cloud", "kind": "cloud",
        "device": remote, "removable": false, "mounted": true, "canEject": false,
        "free": usage.free, "total": usage.total, "used": usage.used, "other": usage.other,
        "state": usage.state,
    })
}

/// The places of every account, in rclone's order.
pub fn places() -> Vec<Value> {
    let accounts = super::accounts();
    if accounts.is_empty() {
        return Vec::new();
    }
    let config = config::load();
    accounts.iter().map(|remote| place(remote, &config.label(remote), &cached(remote))).collect()
}

/// After the backups changed: asks again for the accounts of the backups
/// whose run just ended, and drops the listings those runs wrote to (the
/// run is another process; its state file is the sign).
pub fn after_runs() {
    let config = config::load();
    let mut seen = lock(&FINISHED);
    for backup in &config.backups {
        let finished = super::super::backup::finished(&backup.id);
        let before = seen.insert(backup.id.clone(), finished);
        if before != Some(finished) {
            super::cache::run_ended(backup, finished);
        }
        if before.is_some_and(|before| before != finished) {
            refresh(&backup.remote);
        }
    }
}
