//! The Calendar API calls on one event: get, patch, insert, delete, move
//! and import, plus the `sendUpdates` value for a notify flag.

use serde_json::Value;

use crate::google::Api;
use crate::google::http::{query, segment};
use crate::proto::Failure;

pub(super) fn event_path(calendar: &str, event: &str) -> String {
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

/// `events.move`: the event (id kept) goes to the `destination` calendar
/// of the same account.
pub fn move_event(
    api: &Api,
    account: &str,
    calendar: &str,
    event: &str,
    destination: &str,
) -> Result<Value, Failure> {
    let params = [("destination", destination.to_owned())];
    api.call(account, "POST", &format!("{}/move{}", event_path(calendar, event), query(&params)), None)
}

/// `events.import`: puts back an event under its old `iCalUID`.
pub fn import_event(api: &Api, account: &str, calendar: &str, body: &Value) -> Result<Value, Failure> {
    let params = [("conferenceDataVersion", "1".to_owned())];
    let path = format!("/calendars/{}/events/import{}", segment(calendar), query(&params));
    api.call(account, "POST", &path, Some(body))
}

pub fn send_updates(notify: bool) -> String {
    if notify { "all" } else { "none" }.to_owned()
}
