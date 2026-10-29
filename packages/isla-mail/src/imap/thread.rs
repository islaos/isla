//! `thread` over IMAP: every message of a Gmail thread (All Mail, else
//! Trash or Spam) fetched whole with BODY.PEEK, so reading never marks
//! anything read; and one message by X-GM-MSGID for `send` and
//! `attachment`.

use anyhow::Result;
use serde_json::{Value, json};

use super::cmd::{Fetched, fetch, search};
use super::folders::Folders;
use super::list::row;
use super::{Session, failure};
use crate::mime::{self, Parsed};
use crate::model::Row;
use crate::proto::{Failure, fail};
use crate::threads::group;

const WHOLE: &str = "(UID FLAGS X-GM-THRID X-GM-MSGID X-GM-LABELS INTERNALDATE BODY.PEEK[])";
const HEADERS: &str =
    "(UID FLAGS X-GM-THRID X-GM-MSGID X-GM-LABELS INTERNALDATE BODY.PEEK[HEADER.FIELDS (FROM SUBJECT)])";

/// The messages matching `criteria` in the first of All Mail, Trash and
/// Spam that has any, fetched with `items`.
fn find(s: &mut Session, folders: &Folders, criteria: &str, items: &str) -> Result<Vec<Fetched>> {
    for role in ["all", "trash", "spam"] {
        let Ok(mailbox) = folders.mailbox(role) else { continue };
        s.examine(&mailbox).map_err(failure)?;
        let uids = search(s, criteria, "")?;
        if !uids.is_empty() {
            let mut found = fetch(s, &uids, items)?;
            found.sort_by_key(|f| (f.date, f.uid));
            return Ok(found);
        }
    }
    Ok(Vec::new())
}

pub fn thread(
    s: &mut Session,
    folders: &Folders,
    account: &str,
    me: &str,
    id: &str,
    images: bool,
) -> Result<Value> {
    let id: u64 = id.parse().map_err(|_| Failure::new("invalid", format!("bad thread id `{id}`")))?;
    let found = find(s, folders, &format!("X-GM-THRID {id}"), WHOLE)?;
    if found.is_empty() {
        return fail("notFound", format!("no thread {id}"));
    }
    let mut rows: Vec<Row> = Vec::new();
    let mut messages = Vec::new();
    for f in &found {
        let Some(parsed) = mime::parse(&f.body, images) else { continue };
        let mut message = parsed.message;
        message.id = f.id.to_string();
        message.thread = f.thread.to_string();
        message.account = account.to_owned();
        message.unread = !f.has_flag("\\Seen");
        message.starred = f.has_flag("\\Flagged");
        if message.date == 0 {
            message.date = f.date;
        }
        let mut r = row(&Fetched { body: Vec::new(), ..f.clone() });
        (r.from, r.subject, r.snippet, r.date) =
            (message.from.clone(), message.subject.clone(), message.snippet.clone(), message.date);
        r.attachments = message.attachments.iter().any(|a| !a.inline);
        rows.push(r);
        messages.push(message);
    }
    let Some(grouped) = group(&rows, account, me).into_iter().next() else {
        return fail("imap", "the thread's messages did not parse");
    };
    Ok(json!({ "thread": grouped.thread, "messages": messages }))
}

/// One message by its Gmail id, parsed whole.
pub fn message(s: &mut Session, folders: &Folders, id: &str) -> Result<Parsed> {
    let id: u64 = id.parse().map_err(|_| Failure::new("invalid", format!("bad message id `{id}`")))?;
    let found = find(s, folders, &format!("X-GM-MSGID {id}"), WHOLE)?;
    let Some(f) = found.first() else { return fail("notFound", format!("no message {id}")) };
    mime::parse(&f.body, true).ok_or_else(|| Failure::new("imap", "the message did not parse").into())
}

/// The From, To and Cc of the newest `n` messages of a box, for contacts.
pub fn recent_people(
    s: &mut Session,
    folders: &Folders,
    role: &str,
    n: usize,
) -> Result<Vec<crate::model::Person>> {
    let Ok(mailbox) = folders.mailbox(role) else { return Ok(Vec::new()) };
    s.examine(&mailbox).map_err(failure)?;
    let mut uids = search(s, "", "")?;
    uids.truncate(n);
    let items = "(UID BODY.PEEK[HEADER.FIELDS (FROM TO CC)])";
    Ok(fetch(s, &uids, items)?.iter().flat_map(|f| mime::addresses(&f.body)).collect())
}

/// New INBOX messages as `newMail` shows them (the INBOX is examined).
pub fn arrivals(s: &mut Session, uids: &[u32]) -> Result<Vec<(Fetched, Row)>> {
    let mut out = Vec::new();
    let previews = fetch(s, uids, super::list::PREVIEW)?;
    for f in fetch(s, uids, HEADERS)? {
        let mut r = row(&f);
        r.snippet =
            previews.iter().find(|p| p.uid == f.uid).map(|p| mime::preview(&p.body)).unwrap_or_default();
        out.push((f, r));
    }
    Ok(out)
}
