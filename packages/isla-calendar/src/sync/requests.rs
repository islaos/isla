//! Real mode's read requests: `accounts`, `setAccounts`, `calendars`,
//! `window`, `refresh`, `poll`, `search` (PROTOCOL.md, "Requests").

use anyhow::Result;
use serde_json::{Value, json};

use super::{api, cache, engine, status, worker};
use crate::google::calls::{self, List};
use crate::google::convert::{self, Source};
use crate::model::Event;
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

/// The cached events of the on accounts in `[from, to)`; a range past the
/// synced window widens it and syncs again (a `snapshot` follows).
fn window(req: &Req) -> Result<Value> {
    let (from, to) = (req.i64("from")?, req.i64("to")?);
    let (events, widened) = {
        let mut engine = engine();
        let mut events: Vec<&Event> = engine
            .on
            .iter()
            .filter_map(|id| engine.caches.get(id))
            .flat_map(|c| c.between(from, to))
            .collect();
        events.sort_by_key(|e| (e.start, !e.all_day));
        let events = json!(events);
        let widened = from < engine.from || to > engine.to;
        engine.from = engine.from.min(from);
        engine.to = engine.to.max(to);
        (events, widened)
    };
    if widened {
        worker::queue(worker::all(), true);
    }
    Ok(json!({ "events": events }))
}

/// `events.list?q=` over every readable calendar of the on accounts that
/// read through the API.
fn search(req: &Req) -> Result<Value> {
    let (q, from, to) = (req.str("q")?, req.i64("from")?, req.i64("to")?);
    let calendars: Vec<_> = {
        let engine = engine();
        let api_accounts = engine.on.iter().filter(|id| !engine.feeds.contains_key(*id));
        api_accounts
            .filter_map(|id| engine.caches.get(id))
            .flat_map(|c| c.calendars.iter().filter(|c| c.access_role != "freeBusyReader").cloned())
            .collect()
    };
    let mut events = Vec::new();
    for calendar in &calendars {
        let source =
            Source { account: &calendar.account, calendar: &calendar.id, access_role: &calendar.access_role };
        let mode = List::Search { q: &q, from, to };
        match calls::events_list(api(), &calendar.account, &calendar.id, &mode) {
            Ok(listing) => {
                events.extend(listing.items.iter().filter_map(|item| convert::event(item, &source)))
            }
            Err(failure) if failure.code == "offline" => return Err(failure.into()),
            Err(failure) => eprintln!("isla-calendar: search in {}: {failure}", calendar.id),
        }
    }
    events.sort_by_key(|e| (e.start, !e.all_day));
    Ok(json!({ "events": events }))
}
