//! One account's sync through the API: its calendar list, each calendar's
//! events, then the cache written and the island told (`calendars`,
//! `snapshot`, `synced`, `invite`), or the failure recorded.

use std::collections::HashSet;

use serde_json::json;

use super::cache::{self, AccountCache};
use super::series::sync_calendar;
use super::{api, engine, now_ms, status};
use crate::google::Api;
use crate::google::calls;
use crate::google::convert;
use crate::model::Event;
use crate::proto::{self, Failure};

pub fn sync(account: &str) {
    let (mut cache, from, to) = {
        let engine = engine();
        (engine.caches.get(account).cloned().unwrap_or_default(), engine.from, engine.to)
    };
    if cache.from != from || cache.to != to {
        // A new window: its first fetch, for every calendar.
        cache.sync_tokens.clear();
        cache.from = from;
        cache.to = to;
    }
    let before = cache.clone();
    match fetch(api(), account, &mut cache) {
        Ok(()) => done(account, cache, &before),
        Err(failure) => status::failed(account, &failure),
    }
}

/// Calendars, then each calendar's events. A refused calendar list means
/// the account cannot be read at all: `blocked`.
pub fn fetch(api: &Api, account: &str, cache: &mut AccountCache) -> Result<(), Failure> {
    let list = calls::calendar_list(api, account).map_err(|failure| match failure.code {
        "readOnly" => Failure::new("blocked", failure.message),
        _ => failure,
    })?;
    cache.calendars = list.iter().map(|item| convert::calendar(item, account)).collect();
    let readable: Vec<_> =
        cache.calendars.iter().filter(|c| c.access_role != "freeBusyReader").cloned().collect();
    for calendar in &readable {
        match sync_calendar(api, account, calendar, cache) {
            // One calendar gone or refused does not fail the others.
            Err(failure) if matches!(failure.code, "notFound" | "readOnly" | "gone") => {
                eprintln!("isla-calendar: {account}: calendar {}: {failure}", calendar.id);
            }
            result => result?,
        }
    }
    let ids: HashSet<&str> = readable.iter().map(|c| c.id.as_str()).collect();
    cache.events.retain(|e| ids.contains(e.calendar.as_str()));
    cache.sync_tokens.retain(|id, _| ids.contains(id.as_str()));
    let series: HashSet<String> = cache.events.iter().filter_map(|e| e.recurring_event_id.clone()).collect();
    cache.masters.retain(|id, _| series.contains(id));
    cache.sort();
    Ok(())
}

/// Stores a good sync and tells the island. New invites are only news
/// after the account's first sync.
pub fn done(account: &str, mut cache: AccountCache, before: &AccountCache) {
    cache.synced_at = now_ms();
    cache::save(account, &cache);
    let invites: Vec<Event> = if before.synced_at == 0 { Vec::new() } else { new_invites(&cache, before) };
    let calendars = (cache.calendars != before.calendars).then(|| cache.calendars.clone());
    let snapshot = cache.snapshot(account);
    let at = cache.synced_at;
    engine().caches.insert(account.to_owned(), cache);
    status::online();
    status::set(account, "ok", "");
    if let Some(calendars) = calendars {
        proto::event("calendars", json!({ "account": account, "calendars": calendars }));
    }
    proto::event("snapshot", snapshot);
    proto::event("synced", json!({ "account": account, "at": at }));
    for event in invites {
        proto::event("invite", json!({ "invite": event }));
    }
}

fn new_invites(cache: &AccountCache, before: &AccountCache) -> Vec<Event> {
    let known: HashSet<&str> = before.events.iter().map(|e| e.id.as_str()).collect();
    cache
        .events
        .iter()
        .filter(|e| e.my_response == "needsAction" && !known.contains(e.id.as_str()))
        .cloned()
        .collect()
}
