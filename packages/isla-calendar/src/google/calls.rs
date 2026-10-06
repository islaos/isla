//! The Calendar API endpoints the helper uses: calendarList, events.list
//! (window, sync token, search; every page), get, patch, insert, delete,
//! import and instances.

use chrono::{SecondsFormat, TimeZone, Utc};
use serde_json::Value;

use super::Api;
use super::http::{query, segment};
use crate::proto::Failure;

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

fn pages(api: &Api, account: &str, path: &str, params: Vec<(&str, String)>) -> Result<Listing, Failure> {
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

fn event_path(calendar: &str, event: &str) -> String {
    format!("/calendars/{}/events/{}", segment(calendar), segment(event))
}

pub fn get_event(api: &Api, account: &str, calendar: &str, event: &str) -> Result<Value, Failure> {
    api.call(account, "GET", &event_path(calendar, event), None)
}

pub fn patch_event(
    api: &Api,
    account: &str,
    calendar: &str,
    event: &str,
    body: &Value,
    params: &[(&str, String)],
) -> Result<Value, Failure> {
    api.call(account, "PATCH", &format!("{}{}", event_path(calendar, event), query(params)), Some(body))
}

pub fn insert_event(
    api: &Api,
    account: &str,
    calendar: &str,
    body: &Value,
    params: &[(&str, String)],
) -> Result<Value, Failure> {
    let path = format!("/calendars/{}/events{}", segment(calendar), query(params));
    api.call(account, "POST", &path, Some(body))
}

pub fn delete_event(
    api: &Api,
    account: &str,
    calendar: &str,
    event: &str,
    notify: bool,
) -> Result<(), Failure> {
    let params = [("sendUpdates", send_updates(notify))];
    api.call(account, "DELETE", &format!("{}{}", event_path(calendar, event), query(&params)), None)
        .map(|_| ())
}

/// `events.import`: puts back an event under its old `iCalUID`.
pub fn import_event(api: &Api, account: &str, calendar: &str, body: &Value) -> Result<Value, Failure> {
    let params = [("conferenceDataVersion", "1".to_owned())];
    let path = format!("/calendars/{}/events/import{}", segment(calendar), query(&params));
    api.call(account, "POST", &path, Some(body))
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

pub fn send_updates(notify: bool) -> String {
    if notify { "all" } else { "none" }.to_owned()
}

pub fn rfc3339(ms: i64) -> String {
    Utc.timestamp_millis_opt(ms).single().unwrap_or_default().to_rfc3339_opts(SecondsFormat::Secs, true)
}
