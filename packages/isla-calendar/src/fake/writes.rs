//! Fake answers to the writes (rsvp, create, update, remove, restore) and
//! the ICS fallback (ics, icsClear); each write sends a fresh snapshot.

use serde_json::{Value, json};

use super::edit::{self, apply, insert_series};
use super::reads::Reply;
use super::series::{self, Change};
use super::state::State;
use crate::ics::valid_url;
use crate::model::{Draft, Event, Organizer, Reminders};
use crate::proto::{Failure, Req};

const RESPONSES: [&str; 4] = ["accepted", "declined", "tentative", "needsAction"];

fn email(s: &State, account: &str) -> String {
    s.account(account).map(|a| a.email.clone()).unwrap_or_default()
}

fn draft(req: &Req) -> anyhow::Result<Draft> {
    let value = req.get("draft").cloned().unwrap_or_else(|| json!({}));
    serde_json::from_value(value).map_err(|e| Failure::new("invalid", format!("bad draft: {e}")).into())
}

fn saved(s: &State, account: &str, event: Event) -> Reply {
    Ok((json!({ "event": event }), vec![s.snapshot(account)]))
}

pub fn rsvp(s: &mut State, req: &Req) -> Reply {
    let (account, calendar, id) = (req.str("account")?, req.str("calendar")?, req.str("event")?);
    let response = req.str("response")?;
    if !RESPONSES.contains(&response.as_str()) {
        return Err(Failure::new("invalid", format!("response {response}")).into());
    }
    s.writable(&account, &calendar)?;
    s.event(&account, &id)?;
    let comment = req.get("comment").and_then(Value::as_str).unwrap_or_default().to_owned();
    let email = email(s, &account);
    let e = s.events.iter_mut().find(|e| e.id == id && e.account == account).expect("checked above");
    edit::rsvp(e, &email, &response, &comment);
    let event = e.clone();
    saved(s, &account, event)
}

pub fn create(s: &mut State, req: &Req) -> Reply {
    let (account, calendar) = (req.str("account")?, req.str("calendar")?);
    s.writable(&account, &calendar)?;
    let draft = draft(req)?;
    let (Some(start), Some(end)) = (draft.start, draft.end) else {
        return Err(Failure::new("invalid", "draft needs start and end").into());
    };
    let id = format!("fake{}", s.next_serial());
    let mut e = Event {
        ical_uid: format!("{id}@google.com"),
        html_link: format!("https://www.google.com/calendar/event?eid={id}"),
        id,
        calendar,
        account: account.clone(),
        start,
        end,
        status: "confirmed".into(),
        transparency: "opaque".into(),
        event_type: "default".into(),
        organizer: Organizer { email: email(s, &account), display_name: String::new(), is_self: true },
        my_response: "accepted".into(),
        reminders: Reminders { use_default: true, overrides: vec![] },
        ..Event::default()
    };
    apply(&mut e, &draft, &s.names());
    if req.bool("meet", false) {
        e.meet = Some(series::meet(&e.id));
    }
    let rules = draft.recurrence.clone().unwrap_or_default();
    let event = insert_series(&mut s.events, e, &rules, s.window.1);
    saved(s, &account, event)
}

pub fn update(s: &mut State, req: &Req) -> Reply {
    let (account, calendar, id) = (req.str("account")?, req.str("calendar")?, req.str("event")?);
    s.writable(&account, &calendar)?;
    s.event(&account, &id)?;
    let (draft, names) = (draft(req)?, s.names());
    let scope = req.str("scope").unwrap_or_else(|_| "instance".into());
    let meet = req.get("meet").and_then(Value::as_bool);
    let change = Change { draft: &draft, scope: &scope, meet, names: &names, limit: s.window.1 };
    let event = series::update(&mut s.events, &id, &change).ok_or_else(|| Failure::new("notFound", id))?;
    saved(s, &account, event)
}

pub fn remove(s: &mut State, req: &Req) -> Reply {
    let (account, calendar, id) = (req.str("account")?, req.str("calendar")?, req.str("event")?);
    s.writable(&account, &calendar)?;
    let target = s.event(&account, &id)?.clone();
    let scope = req.str("scope").unwrap_or_else(|_| "instance".into());
    let email = email(s, &account);
    let undo = series::remove(&mut s.events, &target, &scope, &email);
    let token = format!("undo{}", s.next_serial());
    s.undo.insert(token.clone(), undo);
    Ok((json!({ "undo": token }), vec![s.snapshot(&account)]))
}

pub fn restore(s: &mut State, req: &Req) -> Reply {
    let token = req.str("undo")?;
    if s.offline {
        return Err(Failure::new("offline", "fake mode is offline").into());
    }
    let undo = s.undo.remove(&token).ok_or_else(|| Failure::new("notFound", format!("undo {token}")))?;
    let event =
        edit::restore(&mut s.events, &undo).ok_or_else(|| Failure::new("notFound", "nothing to restore"))?;
    saved(s, &undo.account, event)
}

pub fn ics(s: &mut State, req: &Req) -> Reply {
    let (account, url) = (req.str("account")?, req.str("url")?);
    if !valid_url(&url) {
        return Err(Failure::new("invalid", "not a secret iCal address").into());
    }
    if s.offline {
        return Err(Failure::new("offline", "fake mode is offline").into());
    }
    set_ics(s, &account, true)?;
    let count = s.events.iter().filter(|e| e.account == account).count();
    let mut emits = vec![s.accounts_changed()];
    emits.extend(s.sync(&account));
    Ok((json!({ "count": count }), emits))
}

pub fn ics_clear(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    set_ics(s, &account, false)?;
    let mut emits = vec![s.accounts_changed()];
    emits.extend(s.sync(&account));
    Ok((json!({}), emits))
}

fn set_ics(s: &mut State, account: &str, on: bool) -> anyhow::Result<()> {
    s.account(account).ok_or_else(|| Failure::new("notFound", format!("account {account}")))?;
    let a = s.accounts.iter_mut().find(|a| a.id == account).expect("checked above");
    a.ics = on;
    match (on, a.state.as_str()) {
        (true, _) => a.state = "ics".into(),
        (false, "ics") => a.state = "ok".into(),
        _ => {}
    }
    Ok(())
}
