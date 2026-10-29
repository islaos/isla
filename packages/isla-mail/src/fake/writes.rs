//! Fake mode's writes: `act` on whole threads, `send` filed in Sent in
//! the source's thread, `attachment` saved like the real one.

use std::path::PathBuf;

use serde_json::json;

use super::reads::unread;
use super::state::{Mail, State};
use super::{Out, Reply};
use crate::files;
use crate::mime::compose::{self, Draft};
use crate::model::Person;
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

pub fn send(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    let me = s.usable(&account)?.email.clone();
    let draft = Draft {
        mode: req.str("mode")?,
        to: compose::people(req.get("to"))?,
        cc: compose::people(req.get("cc"))?,
        bcc: compose::people(req.get("bcc"))?,
        subject: req.text("subject"),
        text: req.text("text"),
    };
    if !matches!(draft.mode.as_str(), "reply" | "replyAll" | "forward") {
        return fail("invalid", format!("unknown mode `{}`", draft.mode));
    }
    let source_id = req.str("source")?;
    let Some(source) = s.mails.iter().find(|m| m.account == account && m.id == source_id).cloned() else {
        return fail("notFound", format!("no message `{source_id}`"));
    };
    let parsed = source.parsed(false);
    // Built like a real send, so a bad recipient fails the same way.
    compose::build(&draft, &Person::new("", &me), &parsed)?;
    let subject = compose::subject(&draft, &parsed);
    let uid = s.next_uid();
    let files = if draft.forward() {
        source.files.iter().filter(|f| !f.inline).cloned().collect()
    } else {
        Vec::new()
    };
    s.mails.push(Mail {
        uid,
        id: State::new_id(uid),
        account: account.clone(),
        from: Person::new("", &me),
        to: draft.to.clone(),
        cc: draft.cc.clone(),
        date: crate::now_ms(),
        text: compose::body(&draft, &parsed),
        labels: vec!["sent".into()],
        thread: source.thread.clone(),
        subject,
        files,
        ..Mail::default()
    });
    Ok(Out::new(json!({})).event("changed", json!({ "account": account, "boxes": ["sent", "all"] })))
}

pub fn attachment(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    s.usable(&account)?;
    let id = req.str("message")?;
    let index = req.u64("index", u64::MAX) as usize;
    let Some(mail) = s.mails.iter().find(|m| m.account == account && m.id == id) else {
        return fail("notFound", format!("no message `{id}`"));
    };
    let Some(file) = mail.files.get(index) else {
        return fail("notFound", format!("no attachment {index}"));
    };
    let dir = match req.get("dir").and_then(|d| d.as_str()) {
        Some(dir) if !dir.is_empty() => PathBuf::from(dir),
        // Never the real Downloads: fake mode runs in tests.
        _ => std::env::var_os("ISLA_MAIL_DOWNLOADS")
            .map_or_else(|| std::env::temp_dir().join("isla-mail-downloads"), PathBuf::from),
    };
    let path = files::save(&dir, &file.name, &Mail::bytes(file))?;
    Ok(Out::new(json!({ "path": path })))
}
