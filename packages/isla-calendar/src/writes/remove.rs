//! `remove` per scope: delete, cut a series, or decline an invite, each
//! returning the `Action` that `restore` (see `undo`) replays to undo it.

use anyhow::Result;
use serde_json::{Value, json};

use super::undo::{Action, Undo, keep};
use super::{noted, portable, target};
use crate::google::body::rsvp_body;
use crate::google::calls::{delete_event, get_event, patch_event, send_updates};
use crate::google::convert::{strings, time};
use crate::google::rrule::end_before;
use crate::proto::{Failure, Req};
use crate::sync::api;

pub fn remove(req: &Req) -> Result<Value> {
    let (account, calendar, email) = target(req)?;
    let event = req.str("event")?;
    let scope = req.get("scope").and_then(Value::as_str).unwrap_or("instance").to_owned();
    let notify = req.bool("notify", true);
    let current = noted(&account, get_event(api(), &account, &calendar, &event))?;
    let series = current["recurringEventId"].as_str().map(str::to_owned);
    let whole = |id: &str| if scope == "instance" { event.clone() } else { id.to_owned() };
    let target_id = series.as_deref().map_or_else(|| event.clone(), whole);
    let action = if invited(&current, &calendar) {
        decline(&account, &calendar, &email, &target_id, notify)
    } else {
        match (scope.as_str(), series.as_deref()) {
            ("following", Some(master)) => cut(&account, &calendar, master, &current, notify),
            ("all", Some(master)) => delete(&account, &calendar, master, None, notify),
            _ => delete(&account, &calendar, &event, Some(&current), notify),
        }
    };
    let action = noted(&account, action)?;
    let token = keep(Undo { account: account.clone(), calendar, action });
    crate::sync::worker::queue(vec![account], true);
    Ok(json!({ "undo": token }))
}

/// An event someone else organizes, with me among the guests: removing
/// it means declining it.
fn invited(event: &Value, calendar: &str) -> bool {
    let organizer = &event["organizer"];
    let mine = organizer["self"].as_bool() == Some(true) || organizer["email"].as_str() == Some(calendar);
    let guest = event["attendees"]
        .as_array()
        .is_some_and(|people| people.iter().any(|p| p["self"].as_bool() == Some(true)));
    !mine && guest
}

fn decline(account: &str, calendar: &str, email: &str, event: &str, notify: bool) -> Result<Action, Failure> {
    let current = get_event(api(), account, calendar, event)?;
    let me = current["attendees"]
        .as_array()
        .and_then(|people| people.iter().find(|p| p["self"].as_bool() == Some(true)));
    let before = me.and_then(|p| p["responseStatus"].as_str()).unwrap_or("needsAction").to_owned();
    let params = [("sendUpdates", send_updates(notify))];
    patch_event(api(), account, calendar, event, &rsvp_body(&current, email, "declined", None), &params)?;
    let body = rsvp_body(&current, email, &before, None);
    Ok(Action::Patch { event: event.to_owned(), body, notify })
}

/// Deletes an event. A series instance comes back by confirming it again;
/// anything else by importing what it was.
fn delete(
    account: &str,
    calendar: &str,
    event: &str,
    known: Option<&Value>,
    notify: bool,
) -> Result<Action, Failure> {
    let current = match known {
        Some(value) => value.clone(),
        None => get_event(api(), account, calendar, event)?,
    };
    delete_event(api(), account, calendar, event, notify)?;
    if current["recurringEventId"].is_string() {
        return Ok(Action::Patch { event: event.to_owned(), body: json!({ "status": "confirmed" }), notify });
    }
    let mut body = portable(&current);
    body["iCalUID"] = current["iCalUID"].clone();
    body["organizer"] = current["organizer"].clone();
    body["sequence"] = json!(current["sequence"].as_i64().unwrap_or(0) + 1);
    Ok(Action::Import(body))
}

/// "This and following": the series ends before the instance; the undo
/// gives the master its old rules back.
fn cut(
    account: &str,
    calendar: &str,
    master_id: &str,
    instance: &Value,
    notify: bool,
) -> Result<Action, Failure> {
    let master = get_event(api(), account, calendar, master_id)?;
    let at = time(&instance["originalStartTime"]).or_else(|| time(&instance["start"]));
    let (Some((at, all_day)), Some((series_start, _))) = (at, time(&master["start"])) else {
        return Err(Failure::new("invalid", "the instance has no start"));
    };
    if at <= series_start {
        return delete(account, calendar, master_id, Some(&master), notify);
    }
    let rules = strings(&master["recurrence"]);
    let ended = json!({ "recurrence": end_before(&rules, at, all_day) });
    patch_event(api(), account, calendar, master_id, &ended, &[("sendUpdates", send_updates(notify))])?;
    Ok(Action::Patch { event: master_id.to_owned(), body: json!({ "recurrence": rules }), notify })
}
