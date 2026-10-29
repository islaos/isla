//! Fake mode's notification settings and dev controls: `notify`,
//! `fakeArrive` (a new INBOX message through the rules), `fakeState` and
//! `fakeDelay`.

use serde_json::json;

use super::reads::unread;
use super::state::{Mail, State};
use super::{Out, Reply, query};
use crate::model::{Person, snippet};
use crate::proto::{Failure, Req, fail};
use crate::rules::Notify;

pub fn notify(s: &mut State, req: &Req) -> Reply {
    s.notify = Notify::parse(&req.str("mode")?, req.get("rules")).map_err(|e| Failure::new("invalid", e))?;
    let mut out = Out::new(json!({}));
    for account in s.accounts.iter().filter(|a| s.usable(&a.id).is_ok()) {
        out = out.event("unread", unread(s, &account.id));
    }
    Ok(out)
}

pub fn fake_arrive(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    s.usable(&account)?;
    let from: Person = req
        .get("from")
        .map(|v| serde_json::from_value(v.clone()))
        .transpose()
        .map_err(|e| Failure::new("invalid", format!("from: {e}")))?
        .unwrap_or_else(|| Person::new("Sample Sender", "sender@example.com"));
    let category = match req.text("category") {
        empty if empty.is_empty() => "primary".to_owned(),
        category => category,
    };
    let uid = s.next_uid();
    let mail = Mail {
        uid,
        id: State::new_id(uid),
        thread: State::new_id(uid),
        account: account.clone(),
        from,
        to: vec![Person::new("", &s.me(&account))],
        date: crate::now_ms(),
        subject: req.text("subject"),
        text: req.text("text"),
        unread: true,
        labels: vec!["inbox".into()],
        category,
        ..Mail::default()
    };
    let rule = s.notify.verdict(|q| query::matches(&mail, q));
    let message = json!({
        "id": mail.id, "thread": mail.thread, "from": mail.from,
        "subject": mail.subject, "snippet": snippet(&mail.text), "date": mail.date,
    });
    let result = json!({ "id": mail.id, "thread": mail.thread, "rule": rule });
    s.mails.push(mail);
    let mut out = Out::new(result);
    if let Some(rule) = rule {
        out = out.event("newMail", json!({ "account": account, "message": message, "rule": rule }));
    }
    let changed = json!({ "account": account, "boxes": ["inbox", "all"] });
    Ok(out.event("changed", changed).event("unread", unread(s, &account)))
}

pub fn fake_state(s: &mut State, req: &Req) -> Reply {
    let id = req.str("account")?;
    let state = req.str("state")?;
    if !matches!(state.as_str(), "ok" | "reauth" | "mailOff" | "offline" | "error") {
        return fail("invalid", format!("unknown state `{state}`"));
    }
    let Some(account) = s.accounts.iter_mut().find(|a| a.id == id) else {
        return fail("notFound", format!("no account `{id}`"));
    };
    account.mail_enabled = state != "mailOff";
    account.attention = state == "reauth";
    account.reason = if state == "ok" { String::new() } else { format!("forced by fakeState: {state}") };
    account.state = state;
    Ok(Out::new(json!({})).event("accounts", json!({ "accounts": s.accounts })))
}

/// Delays every reply by `ms` (0 turns it off), and lets `list` send a
/// cached first page ahead of it.
pub fn fake_delay(s: &mut State, req: &Req) -> Reply {
    s.delay_ms = req.u64("ms", 0).min(60_000);
    Ok(Out::new(json!({})))
}
