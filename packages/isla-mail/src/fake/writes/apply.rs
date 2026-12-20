//! `act` in fake mode: an op applied to every message of the threads.

use serde_json::json;

use crate::fake::reads::unread;
use crate::fake::state::{Mail, State};
use crate::fake::{Out, Reply};
use crate::proto::{Req, fail};

/// What an op does to one message; false for an unknown op.
fn apply(mail: &mut Mail, op: &str, label: &str, inbox: Option<bool>) -> bool {
    let set = |labels: &mut Vec<String>, label: &str, on: bool| {
        labels.retain(|l| l != label);
        if on {
            labels.push(label.to_owned());
        }
    };
    match op {
        "archive" | "unarchive" => set(&mut mail.labels, "inbox", op == "unarchive"),
        "trash" | "spam" => (mail.trash, mail.spam) = (op == "trash", op == "spam"),
        // Back where it was, the Inbox included, unless `inbox` says.
        "untrash" | "notSpam" => {
            (mail.trash, mail.spam) = (false, false);
            if let Some(on) = inbox {
                set(&mut mail.labels, "inbox", on);
            }
        }
        "read" | "unread" => mail.unread = op == "unread",
        "star" | "unstar" => mail.starred = op == "star",
        "important" | "notImportant" => mail.important = op == "important",
        "label" | "unlabel" => set(&mut mail.labels, label, op == "label"),
        _ => return false,
    }
    true
}

pub fn act(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    s.usable(&account)?;
    let op = req.str("op")?;
    let threads = req.strings("threads");
    let label = req.text("label");
    let inbox = req.get("inbox").and_then(serde_json::Value::as_bool);
    if op.ends_with("label") && label.is_empty() {
        return fail("invalid", "`label` is missing");
    }
    if !apply(&mut Mail::default(), &op, &label, None) {
        return fail("invalid", format!("unknown op `{op}`"));
    }
    if !threads.iter().all(|t| s.mails.iter().any(|m| m.account == account && &m.thread == t)) {
        return fail("notFound", "a thread is gone");
    }
    for mail in s.mails.iter_mut().filter(|m| m.account == account && threads.contains(&m.thread)) {
        apply(mail, &op, &label, inbox);
    }
    if op == "label" {
        let labels = s.labels.entry(account.clone()).or_default();
        if !labels.contains(&label) {
            labels.push(label);
            labels.sort();
        }
    }
    Ok(Out::new(json!({})).event("unread", unread(s, &account)))
}
