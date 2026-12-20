//! Real mode's writes: `rsvp`, `create`, `update`, `move`, `remove`, `restore`
//! (PROTOCOL.md, "Requests"). Each answers with Google's result and syncs
//! the account again.

mod basic;
mod moving;
mod portable;
mod remove;
mod undo;
mod update;

use anyhow::Result;
use serde_json::{Value, json};

use crate::google::calls::get_event;
use crate::google::convert::{self, Source, strings};
use crate::model::Draft;
use crate::proto::{Failure, Handled, Req};
use crate::sync::{api, engine, status, worker};

use portable::{apply_meet, portable};

pub fn handle(req: Req) -> Handled {
    let work: fn(&Req) -> Result<Value> = match req.cmd.as_str() {
        "rsvp" => basic::rsvp,
        "create" => basic::create,
        "update" => update::update,
        "move" => moving::move_event,
        "remove" => remove::remove,
        "restore" => undo::restore,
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
