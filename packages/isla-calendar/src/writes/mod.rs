//! Real mode's writes: `rsvp`, `create`, `update`, `remove`, `restore`
//! (PROTOCOL.md, "Requests"). Each answers with Google's result and syncs
//! the account again.

mod remove;
mod update;

use anyhow::Result;
use serde_json::{Value, json};

use crate::google::body::{draft_body, local_zone, meet_request, rsvp_body, write_query};
use crate::google::calls::{self, get_event, insert_event, patch_event};
use crate::google::convert::{self, Source, strings};
use crate::model::Draft;
use crate::proto::{Failure, Handled, Req};
use crate::sync::{api, engine, status, worker};

pub fn handle(req: Req) -> Handled {
    let work: fn(&Req) -> Result<Value> = match req.cmd.as_str() {
        "rsvp" => rsvp,
        "create" => create,
        "update" => update::update,
        "remove" => remove::remove,
        "restore" => remove::restore,
        _ => return Err(req),
    };
    req.spawn(work);
    Ok(())
}

/// `(account, calendar, account email)` of a write; an account read from
/// its ICS address is read only.
fn target(req: &Req) -> Result<(String, String, String)> {
    let account = req.str("account")?;
    let calendar = req.str("calendar")?;
    let engine = engine();
    if engine.feeds.contains_key(&account) {
        return Err(Failure::new("readOnly", "the account is read from its iCal address").into());
    }
    let email = engine.email(&account).unwrap_or_else(|| calendar.clone());
    Ok((account, calendar, email))
}

fn draft(req: &Req) -> Result<Draft> {
    let value = req.get("draft").cloned().unwrap_or_else(|| json!({}));
    serde_json::from_value(value).map_err(|error| Failure::new("invalid", format!("draft: {error}")).into())
}

/// A failed write that says something about the account (a new sign in,
/// a block) updates its state too.
fn noted<T>(account: &str, result: Result<T, Failure>) -> Result<T, Failure> {
    if let Err(failure) = &result
        && matches!(failure.code, "reauth" | "blocked" | "apiDisabled" | "offline")
    {
        status::failed(account, failure);
    }
    // 410 on a write: the event is already gone.
    result.map_err(|failure| match failure.code {
        "gone" => Failure::new("notFound", failure.message),
        _ => failure,
    })
}

/// `{"event": Event}` from Google's answer, with the series' rules; the
/// account syncs again.
fn answer(account: &str, calendar: &str, item: &Value) -> Result<Value> {
    let role = engine()
        .caches
        .get(account)
        .and_then(|c| c.calendars.iter().find(|c| c.id == calendar).map(|c| c.access_role.clone()))
        .unwrap_or_else(|| "owner".into());
    let source = Source { account, calendar, access_role: &role };
    let mut event =
        convert::event(item, &source).ok_or_else(|| Failure::new("notFound", "the event is cancelled"))?;
    if let Some(series) = event.recurring_event_id.clone() {
        let known = engine().caches.get(account).and_then(|c| c.masters.get(&series).cloned());
        event.recurrence = match known {
            Some(rules) => rules,
            None => get_event(api(), account, calendar, &series)
                .map(|m| strings(&m["recurrence"]))
                .unwrap_or_default(),
        };
    }
    convert::describe(&mut event);
    worker::queue(vec![account.to_owned()], true);
    Ok(json!({ "event": event }))
}

fn rsvp(req: &Req) -> Result<Value> {
    let (account, calendar, email) = target(req)?;
    let event = req.str("event")?;
    let response = req.str("response")?;
    if !matches!(response.as_str(), "accepted" | "declined" | "tentative" | "needsAction") {
        return Err(Failure::new("invalid", format!("unknown response `{response}`")).into());
    }
    let comment = req.get("comment").and_then(Value::as_str);
    let current = noted(&account, get_event(api(), &account, &calendar, &event))?;
    let patch = rsvp_body(&current, &email, &response, comment);
    let params = [("sendUpdates", calls::send_updates(true))];
    let saved = noted(&account, patch_event(api(), &account, &calendar, &event, &patch, &params))?;
    answer(&account, &calendar, &saved)
}

fn create(req: &Req) -> Result<Value> {
    let (account, calendar, _) = target(req)?;
    let mut body = draft_body(&draft(req)?, None, &local_zone())?;
    if req.bool("meet", false) {
        body["conferenceData"] = meet_request();
    }
    let query = write_query(req.bool("notify", true));
    let saved = noted(&account, insert_event(api(), &account, &calendar, &body, &query))?;
    answer(&account, &calendar, &saved)
}

/// Adds or removes the Meet link per the request's optional `meet`.
fn apply_meet(req: &Req, body: &mut Value, current: &Value) {
    let has = !current["conferenceData"].is_null() || current["hangoutLink"].is_string();
    match req.get("meet").and_then(Value::as_bool) {
        Some(true) if !has => body["conferenceData"] = meet_request(),
        Some(false) if has => body["conferenceData"] = Value::Null,
        _ => {}
    }
}

/// The parts of an event worth copying into a new one (`events.import`
/// or a split series' insert): no ids, no server fields.
fn portable(event: &Value) -> Value {
    const KEYS: &[&str] = &[
        "summary",
        "description",
        "location",
        "start",
        "end",
        "recurrence",
        "attendees",
        "reminders",
        "transparency",
        "visibility",
        "colorId",
        "conferenceData",
        "guestsCanModify",
        "guestsCanInviteOthers",
        "guestsCanSeeOtherGuests",
        "extendedProperties",
    ];
    let mut copy = serde_json::Map::new();
    for key in KEYS {
        if let Some(value) = event.get(*key).filter(|v| !v.is_null()) {
            copy.insert((*key).to_owned(), value.clone());
        }
    }
    if let Some(conference) = copy.get_mut("conferenceData").and_then(Value::as_object_mut) {
        conference.remove("createRequest");
    }
    Value::Object(copy)
}
