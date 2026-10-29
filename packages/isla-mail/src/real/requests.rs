//! Real mode's requests (PROTOCOL.md, "Requests"), each on its own
//! thread: reads and acts over IMAP, `send` over SMTP, the notification
//! settings.

use std::path::PathBuf;

use anyhow::Result;
use serde_json::{Value, json};

use super::{account, box_ids, cache, engine, read_goa, session, watch};
use crate::imap::list::{Ask, list};
use crate::imap::{act, boxes, thread};
use crate::mime::compose::{self, Draft};
use crate::model::{CATEGORIES, Person, rank_people};
use crate::proto::{self, Failure, Handled, Req, fail};
use crate::rules::Notify;
use crate::{files, smtp};

type Work = fn(&Req) -> Result<Value>;

const WORK: &[(&str, Work)] = &[
    ("accounts", accounts),
    ("boxes", boxes),
    ("list", list_threads),
    ("thread", open_thread),
    ("act", act),
    ("send", send),
    ("attachment", attachment),
    ("contacts", contacts),
    ("notify", notify),
    ("refresh", refresh),
];

pub fn handle(req: Req) -> Handled {
    match WORK.iter().find(|(cmd, _)| *cmd == req.cmd) {
        Some((_, work)) => {
            let work = *work;
            req.spawn(work);
            Ok(())
        }
        None => Err(req),
    }
}

fn accounts(_req: &Req) -> Result<Value> {
    Ok(json!(read_goa()?))
}

/// The boxes, then the categories' unread counts on the same session.
fn boxes(req: &Req) -> Result<Value> {
    let id = req.str("account")?;
    session(&id, |s, folders| {
        let list = boxes::boxes(s, folders, &id)?;
        s.examine("INBOX").map_err(crate::imap::failure)?;
        let mut categories = serde_json::Map::new();
        for category in CATEGORIES {
            categories.insert(category.to_string(), boxes::category_unread(s, category)?.into());
        }
        Ok(json!({ "boxes": list, "categories": categories }))
    })
}

fn list_threads(req: &Req) -> Result<Value> {
    let id = req.str("account")?;
    let me = account(&id)?.email;
    let (box_id, category, query, cursor) =
        (req.str("box")?, req.text("category"), req.text("query"), req.text("cursor"));
    let limit = req.u64("limit", 50).clamp(1, 500) as usize;
    let first = cursor.is_empty() && query.trim().is_empty();
    if first && let Some(mut cached) = cache::read(&id, &box_id, &category) {
        cached["cached"] = true.into();
        req.part(cached);
    }
    let ask = Ask {
        account: &id,
        me: &me,
        box_id: &box_id,
        category: &category,
        query: &query,
        cursor: &cursor,
        limit,
    };
    let (threads, next, more) = session(&id, |s, folders| list(s, folders, &ask))?;
    let result = json!({ "threads": threads, "cursor": next, "more": more });
    if first {
        cache::write(&id, &box_id, &category, &result);
    }
    Ok(result)
}

fn open_thread(req: &Req) -> Result<Value> {
    let id = req.str("account")?;
    let me = account(&id)?.email;
    let thread_id = req.str("thread")?;
    let images = req.bool("images", false);
    session(&id, |s, folders| thread::thread(s, folders, &id, &me, &thread_id, images))
}

fn act(req: &Req) -> Result<Value> {
    let id = req.str("account")?;
    let (op, label, threads) = (req.str("op")?, req.text("label"), req.strings("threads"));
    act::check(&op, &label)?;
    if threads.is_empty() {
        return fail("invalid", "no thread");
    }
    let inbox = req.get("inbox").and_then(Value::as_bool);
    session(&id, |s, folders| act::act(s, folders, &threads, &op, &label, inbox))?;
    watch::report_later(&id);
    Ok(json!({}))
}

fn send(req: &Req) -> Result<Value> {
    let id = req.str("account")?;
    let email = account(&id)?.email;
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
    let source = session(&id, |s, folders| thread::message(s, folders, &source_id))?;
    let message = compose::build(&draft, &Person::new("", &email), &source)?;
    smtp::send(&id, &email, &message)?;
    proto::event("changed", json!({ "account": id, "boxes": ["sent", "all"] }));
    Ok(json!({}))
}

fn attachment(req: &Req) -> Result<Value> {
    let id = req.str("account")?;
    let message = req.str("message")?;
    let index = req.u64("index", u64::MAX) as usize;
    let dir = match req.text("dir") {
        dir if dir.is_empty() => files::downloads(),
        dir => PathBuf::from(dir),
    };
    let parsed = session(&id, |s, folders| thread::message(s, folders, &message))?;
    let (Some(info), Some(bytes)) = (parsed.message.attachments.get(index), parsed.files.get(index)) else {
        return fail("notFound", format!("no attachment {index}"));
    };
    Ok(json!({ "path": files::save(&dir, &info.name, bytes)? }))
}

fn contacts(req: &Req) -> Result<Value> {
    let id = req.str("account")?;
    let me = account(&id)?.email;
    let known = engine().contacts.get(&id).cloned();
    let people = match known {
        Some(people) => people,
        None => {
            let people = session(&id, |s, folders| {
                let mut people = thread::recent_people(s, folders, "sent", 300)?;
                people.extend(thread::recent_people(s, folders, "inbox", 300)?);
                Ok(people)
            })?;
            engine().contacts.insert(id.clone(), people.clone());
            people
        }
    };
    Ok(json!(rank_people(&people, &me, &req.text("query"))))
}

fn notify(req: &Req) -> Result<Value> {
    let settings =
        Notify::parse(&req.str("mode")?, req.get("rules")).map_err(|e| Failure::new("invalid", e))?;
    engine().notify = settings;
    for account in engine().accounts.iter().filter(|a| a.mail_enabled) {
        watch::report_later(&account.id);
    }
    Ok(json!({}))
}

fn refresh(req: &Req) -> Result<Value> {
    let only = req.text("account");
    let list = read_goa()?;
    for account in list.iter().filter(|a| a.mail_enabled && (only.is_empty() || a.id == only)) {
        let mut engine = engine();
        engine.folders.remove(&account.id);
        engine.contacts.remove(&account.id);
        drop(engine);
        let id = account.id.clone();
        std::thread::spawn(move || {
            if watch::report(&id).is_ok() {
                proto::event("changed", json!({ "account": id, "boxes": box_ids(&id) }));
            }
        });
    }
    Ok(json!({}))
}
