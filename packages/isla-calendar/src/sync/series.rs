//! One calendar's events into an account cache: the window's first fetch
//! or the changes since its sync token (410 drops the token and fetches
//! the window again), then the rules of the recurring series it holds.

use std::collections::HashSet;

use serde_json::Value;

use super::cache::AccountCache;
use crate::google::calls::{self, List, Listing};
use crate::google::convert::{self, Source};
use crate::google::{Api, convert::strings};
use crate::model::Calendar;
use crate::proto::Failure;

pub fn sync_calendar(
    api: &Api,
    account: &str,
    calendar: &Calendar,
    cache: &mut AccountCache,
) -> Result<(), Failure> {
    let (listing, full) = listing(api, account, &calendar.id, cache)?;
    let source = Source { account, calendar: &calendar.id, access_role: &calendar.access_role };
    let mut series: HashSet<String> = HashSet::new();
    if full {
        cache.events.retain(|e| e.calendar != calendar.id);
    } else {
        let changed: HashSet<&str> = listing.items.iter().filter_map(|item| item["id"].as_str()).collect();
        cache.events.retain(|e| e.calendar != calendar.id || !changed.contains(e.id.as_str()));
    }
    for item in &listing.items {
        if let Some(id) = item["recurringEventId"].as_str() {
            series.insert(id.to_owned());
        }
        if let Some(event) = convert::event(item, &source)
            && event.end > cache.from
            && event.start < cache.to
        {
            cache.events.push(event);
        }
    }
    if full {
        let mine = |e: &&crate::model::Event| e.calendar == calendar.id;
        series.extend(cache.events.iter().filter(mine).filter_map(|e| e.recurring_event_id.clone()));
    }
    masters(api, account, &calendar.id, &series, cache)?;
    match listing.next_sync {
        Some(token) => cache.sync_tokens.insert(calendar.id.clone(), token),
        None => cache.sync_tokens.remove(&calendar.id),
    };
    Ok(())
}

/// The changes since the calendar's token, or (no token, or 410) the
/// whole window; `true` when it is the whole window.
fn listing(
    api: &Api,
    account: &str,
    calendar: &str,
    cache: &mut AccountCache,
) -> Result<(Listing, bool), Failure> {
    let window = List::Window { from: cache.from, to: cache.to };
    let Some(token) = cache.sync_tokens.get(calendar).cloned() else {
        return Ok((calls::events_list(api, account, calendar, &window)?, true));
    };
    match calls::events_list(api, account, calendar, &List::Changes(&token)) {
        Err(failure) if failure.code == "gone" => {
            cache.sync_tokens.remove(calendar);
            Ok((calls::events_list(api, account, calendar, &window)?, true))
        }
        result => Ok((result?, false)),
    }
}

/// Fetches the masters of `series` (their `recurrence`) and puts the rules
/// and their readable text on the calendar's instances.
fn masters(
    api: &Api,
    account: &str,
    calendar: &str,
    series: &HashSet<String>,
    cache: &mut AccountCache,
) -> Result<(), Failure> {
    for id in series {
        match calls::get_event(api, account, calendar, id) {
            Ok(master) => {
                cache.masters.insert(id.clone(), rules(&master));
            }
            Err(failure) if matches!(failure.code, "notFound" | "gone" | "readOnly") => {}
            Err(failure) => return Err(failure),
        }
    }
    for event in cache.events.iter_mut().filter(|e| e.calendar == calendar) {
        if let Some(rules) = event.recurring_event_id.as_ref().and_then(|id| cache.masters.get(id)) {
            event.recurrence.clone_from(rules);
        }
        convert::describe(event);
    }
    Ok(())
}

fn rules(master: &Value) -> Vec<String> {
    strings(&master["recurrence"])
}
