//! The requests that read or write a mailbox's messages: `list`, `thread`,
//! `act`, `send` and `attachment`.

use std::path::PathBuf;

use anyhow::Result;
use serde_json::{Value, json};

use crate::imap::list::{Ask, list};
use crate::imap::{act, thread};
use crate::mime::compose::{self, Draft};
use crate::model::Person;
use crate::proto::{self, Req, fail};
use crate::real::{account, cache, session, watch};
use crate::{files, smtp};

pub(super) fn list_threads(req: &Req) -> Result<Value> {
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

pub(super) fn open_thread(req: &Req) -> Result<Value> {
    let id = req.str("account")?;
    let me = account(&id)?.email;
    let thread_id = req.str("thread")?;
    let images = req.bool("images", false);
    session(&id, |s, folders| thread::thread(s, folders, &id, &me, &thread_id, images))
}

pub(super) fn act(req: &Req) -> Result<Value> {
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

pub(super) fn send(req: &Req) -> Result<Value> {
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

pub(super) fn attachment(req: &Req) -> Result<Value> {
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
