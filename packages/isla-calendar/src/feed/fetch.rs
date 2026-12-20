//! The secret address fetched and parsed into an account cache.

use std::time::Instant;

use crate::google::http::HttpRequest;
use crate::ics;
use crate::model::{Calendar, Event};
use crate::proto::Failure;
use crate::sync::cache::AccountCache;
use crate::sync::{account, api, engine};

use super::Feed;

pub(super) struct Fetched {
    pub(super) calendar: Calendar,
    pub(super) events: Vec<Event>,
}

/// GETs the address (`If-None-Match` with the last `ETag`); `None` when
/// it did not change.
pub(super) fn fetch(account: &str, feed: &mut Feed) -> Result<Option<Fetched>, Failure> {
    let mut headers = Vec::new();
    if !feed.etag.is_empty() {
        headers.push(("If-None-Match", feed.etag.clone()));
    }
    let request = HttpRequest { method: "GET", url: feed.url.clone(), headers, body: None };
    let response = api().transport.send(&request).map_err(|error| Failure::new("offline", error.0))?;
    feed.fetched = Some(Instant::now());
    match response.status {
        304 => return Ok(None),
        200..=299 => {}
        // Admins can turn secret addresses off for the domain.
        403 | 404 => {
            return Err(Failure::new(
                "blocked",
                format!("{} the secret address is not readable", response.status),
            ));
        }
        status => return Err(Failure::new("http", format!("{status} fetching the secret address"))),
    }
    feed.etag = response.etag;
    let id = calendar_id(&feed.url);
    let (from, to) = {
        let engine = engine();
        (engine.from, engine.to)
    };
    let events =
        ics::parse(&response.body, account, &id, from, to).map_err(|error| Failure::new("invalid", error))?;
    let name = engine().email(account).unwrap_or_else(|| id.clone());
    let calendar = Calendar {
        id,
        account: account.to_owned(),
        name,
        color: "#4986e7".into(),
        access_role: "reader".into(),
        primary: true,
        selected: true,
        default_reminders: Vec::new(),
    };
    Ok(Some(Fetched { calendar, events }))
}

/// `.../calendar/ical/<id>/private-<hex>/basic.ics` gives `<id>`, decoded.
fn calendar_id(url: &str) -> String {
    let encoded = url.split("/ical/").nth(1).and_then(|rest| rest.split('/').next()).unwrap_or_default();
    percent_encoding::percent_decode_str(encoded).decode_utf8_lossy().into_owned()
}

/// The fetched events as the account's cache. `first`: the address was
/// just set, so nothing in it counts as a new invite.
pub(super) fn store(account_id: &str, fetched: Fetched, first: bool) {
    let before = if first {
        AccountCache::default()
    } else {
        engine().caches.get(account_id).cloned().unwrap_or_default()
    };
    let (from, to) = {
        let engine = engine();
        (engine.from, engine.to)
    };
    let mut cache = AccountCache {
        calendars: vec![fetched.calendar],
        events: fetched.events,
        from,
        to,
        ..AccountCache::default()
    };
    cache.sort();
    account::done(account_id, cache, &before);
}
