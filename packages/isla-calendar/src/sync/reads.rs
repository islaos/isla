//! The read requests that return events: `window` from the cache and
//! `search` through the API.

use anyhow::Result;
use serde_json::{Value, json};

use super::{api, engine, worker};
use crate::google::calls::{self, List};
use crate::google::convert::{self, Source};
use crate::model::Event;
use crate::proto::Req;

/// The cached events of the on accounts in `[from, to)`; a range past the
/// synced window widens it and syncs again (a `snapshot` follows).
pub(super) fn window(req: &Req) -> Result<Value> {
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
pub(super) fn search(req: &Req) -> Result<Value> {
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
