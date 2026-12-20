//! Real mode's read requests: `accounts`, `setAccounts`, `calendars`,
//! `window`, `refresh`, `poll`, `search` (PROTOCOL.md, "Requests"). The
//! two that read events, `window` and `search`, live in `reads`.

use anyhow::Result;
use serde_json::{Value, json};

use super::reads::{search, window};
use super::{cache, engine, status, worker};
use crate::proto::{self, Failure, Handled, Req};

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "accounts" => req.spawn(|_| {
            status::read_goa()?;
            Ok(json!({ "accounts": status::accounts_json() }))
        }),
        "setAccounts" => {
            let result = set_accounts(&req);
            req.finish(result);
        }
        "calendars" => {
            let result = calendars(&req);
            req.finish(result);
        }
        "window" => {
            let result = window(&req);
            req.finish(result);
        }
        "refresh" => {
            worker::queue(worker::all(), true);
            req.ok(json!({}));
        }
        "poll" => {
            let result = req.i64("seconds").map(|s| worker::period(s.max(0) as u64)).map(|()| json!({}));
            req.finish(result);
        }
        "search" => req.spawn(search),
        _ => return Err(req),
    }
    Ok(())
}

/// The accounts to sync: new ones show their disk cache right away and
/// sync now; the others are forgotten. The accounts' states as known now
/// follow (`accountsChanged`), so the island never waits for a sync to
/// learn that an account needs a new sign in.
fn set_accounts(req: &Req) -> Result<Value> {
    let on: Vec<String> = req
        .get("on")
        .and_then(Value::as_array)
        .ok_or_else(|| Failure::new("invalid", "missing array `on`"))?
        .iter()
        .filter_map(|v| v.as_str().map(str::to_owned))
        .collect();
    let mut snapshots = Vec::new();
    let added: Vec<String> = {
        let mut engine = engine();
        let added: Vec<String> = on.iter().filter(|id| !engine.on.contains(id)).cloned().collect();
        engine.caches.retain(|id, _| on.contains(id));
        for id in &added {
            let loaded = cache::load(id).unwrap_or_default();
            if loaded.synced_at > 0 {
                snapshots.push(loaded.snapshot(id));
            }
            engine.caches.insert(id.clone(), loaded);
        }
        engine.on = on;
        added
    };
    for snapshot in snapshots {
        proto::event("snapshot", snapshot);
    }
    status::emit_accounts();
    if !added.is_empty() {
        worker::queue(added, true);
    }
    Ok(json!({}))
}

/// From the cache; a sync of the account follows (and its `calendars`
/// event if they changed).
fn calendars(req: &Req) -> Result<Value> {
    let account = req.str("account")?;
    let list = engine().caches.get(&account).map(|c| c.calendars.clone()).unwrap_or_default();
    worker::queue(vec![account], false);
    Ok(json!({ "calendars": list }))
}
