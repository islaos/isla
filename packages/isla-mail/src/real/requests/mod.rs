//! Real mode's requests (PROTOCOL.md, "Requests"), each on its own
//! thread: reads and acts over IMAP, `send` over SMTP, the notification
//! settings.

use anyhow::Result;
use serde_json::{Value, json};

mod mail;

use super::{account, box_ids, engine, read_goa, session, watch};
use crate::imap::{boxes, thread};
use crate::model::{CATEGORIES, rank_people};
use crate::proto::{self, Failure, Handled, Req};
use crate::rules::Notify;
use mail::{act, attachment, list_threads, open_thread, send};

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
