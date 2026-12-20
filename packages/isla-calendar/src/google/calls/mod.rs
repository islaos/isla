//! The Calendar API endpoints the helper uses: calendarList, events.list
//! (window, sync token, search; every page) and instances. The calls on
//! one event live in `event_calls` and are re-exported here.

mod event_calls;

use chrono::{SecondsFormat, TimeZone, Utc};
use serde_json::Value;

use super::Api;
use super::http::{query, segment};
use crate::proto::Failure;
use event_calls::event_path;
pub use event_calls::{
    delete_event, get_event, import_event, insert_event, move_event, patch_event, send_updates,
};

/// Every page of one list call's `items`, and the final `nextSyncToken`.
#[derive(Debug, Default)]
pub struct Listing {
    pub items: Vec<Value>,
    pub next_sync: Option<String>,
}

/// What an `events.list` asks for.
pub enum List<'a> {
    /// The first fetch of a window (gives a `nextSyncToken`).
    Window { from: i64, to: i64 },
    /// The changes since a sync token (deleted ones included).
    Changes(&'a str),
    /// A text search over a range.
    Search { q: &'a str, from: i64, to: i64 },
}

pub fn calendar_list(api: &Api, account: &str) -> Result<Vec<Value>, Failure> {
    let base = vec![("maxResults", "250".to_owned())];
    Ok(pages(api, account, "/users/me/calendarList", base)?.items)
}

pub fn events_list(api: &Api, account: &str, calendar: &str, mode: &List) -> Result<Listing, Failure> {
    let mut params = vec![("singleEvents", "true".to_owned()), ("maxResults", "2500".to_owned())];
    match mode {
        // No `orderBy`: Google leaves `nextSyncToken` out when it is set
        // (the helper sorts by start itself).
        List::Window { from, to } => {
            params.push(("showDeleted", "false".to_owned()));
            params.push(("timeMin", rfc3339(*from)));
            params.push(("timeMax", rfc3339(*to)));
        }
        List::Changes(token) => params.push(("syncToken", (*token).to_owned())),
        List::Search { q, from, to } => {
            params.push(("q", (*q).to_owned()));
            params.push(("orderBy", "startTime".to_owned()));
            params.push(("timeMin", rfc3339(*from)));
            params.push(("timeMax", rfc3339(*to)));
        }
    }
    pages(api, account, &format!("/calendars/{}/events", segment(calendar)), params)
}

pub(super) fn pages(
    api: &Api,
    account: &str,
    path: &str,
    params: Vec<(&str, String)>,
) -> Result<Listing, Failure> {
    let mut listing = Listing::default();
    let mut page_token: Option<String> = None;
    loop {
        let mut pairs = params.clone();
        if let Some(token) = &page_token {
            pairs.push(("pageToken", token.clone()));
        }
        let page = api.call(account, "GET", &format!("{path}{}", query(&pairs)), None)?;
        if let Some(items) = page["items"].as_array() {
            listing.items.extend(items.iter().cloned());
        }
        match page["nextPageToken"].as_str() {
            Some(next) => page_token = Some(next.to_owned()),
            None => {
                listing.next_sync = page["nextSyncToken"].as_str().map(str::to_owned);
                return Ok(listing);
            }
        }
    }
}

/// How many instances of a series start before `before` (cancelled ones
/// too, as an RRULE `COUNT` counts them).
pub fn instances_before(
    api: &Api,
    account: &str,
    calendar: &str,
    master: &str,
    before: i64,
) -> Result<usize, Failure> {
    let params = vec![
        ("showDeleted", "true".to_owned()),
        ("maxResults", "2500".to_owned()),
        ("timeMax", rfc3339(before)),
    ];
    let path = format!("{}/instances", event_path(calendar, master));
    Ok(pages(api, account, &path, params)?.items.len())
}

pub fn rfc3339(ms: i64) -> String {
    Utc.timestamp_millis_opt(ms).single().unwrap_or_default().to_rfc3339_opts(SecondsFormat::Secs, true)
}
