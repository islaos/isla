//! The rows of listed threads: fetched headers, then snippets and
//! attachments for the page's rows.

use std::collections::HashMap;

use anyhow::Result;

use super::Ask;
use crate::imap::cmd::{fetch, search, uid_set};
use crate::imap::folders::decode;
use crate::imap::{Session, failure, pool};
use crate::mime;
use crate::model::Row;

/// Sessions the page's snippets are fetched on at once.
const PARALLEL: usize = 4;
const ROW: &str =
    "(UID FLAGS X-GM-THRID X-GM-MSGID X-GM-LABELS INTERNALDATE BODY.PEEK[HEADER.FIELDS (FROM SUBJECT)])";
/// The MIME headers and the first bytes of the body, enough for a
/// snippet (all the headers can fill those bytes on their own).
pub const PREVIEW: &str = "(UID BODY.PEEK[HEADER.FIELDS (MIME-VERSION CONTENT-TYPE CONTENT-TRANSFER-ENCODING)] BODY.PEEK[TEXT]<0.8192>)";

/// `X-GM-THRID a` or `(OR X-GM-THRID a OR X-GM-THRID b X-GM-THRID c)`.
pub fn any_thread(threads: &[String]) -> String {
    let each: Vec<String> = threads.iter().map(|t| format!("X-GM-THRID {t}")).collect();
    match each.len() {
        0 => "UID 0".into(),
        1 => each[0].clone(),
        n => format!("({}{})", "OR ".repeat(n - 1), each.join(" ")),
    }
}

/// Every message of `threads` in the examined box that matches `raw`.
pub(super) fn rows_of(s: &mut Session, threads: &[String], raw: &str) -> Result<Vec<Row>> {
    if threads.is_empty() {
        return Ok(Vec::new());
    }
    let uids = search(s, &any_thread(threads), raw)?;
    Ok(fetch(s, &uids, ROW)?.iter().map(row).collect())
}

pub fn row(f: &crate::imap::cmd::Fetched) -> Row {
    let (from, subject) = mime::headers(&f.body);
    Row {
        uid: f.uid,
        thread: f.thread.to_string(),
        id: f.id.to_string(),
        from,
        subject,
        date: f.date,
        unread: !f.has_flag("\\Seen"),
        starred: f.has_flag("\\Flagged"),
        important: f.labels.iter().any(|l| l.eq_ignore_ascii_case("\\Important")),
        labels: f.labels.iter().filter(|l| !l.starts_with('\\')).map(|l| decode(l)).collect(),
        ..Row::default()
    }
}

/// Snippets (from the newest message of each thread) and attachments.
pub(super) fn decorate(s: &mut Session, mailbox: &str, rows: &mut [Row], ask: &Ask) -> Result<()> {
    if rows.is_empty() {
        return Ok(());
    }
    let mut newest: HashMap<&str, (i64, u32)> = HashMap::new();
    for r in rows.iter() {
        let top = newest.entry(r.thread.as_str()).or_insert((r.date, r.uid));
        *top = (*top).max((r.date, r.uid));
    }
    let tops: Vec<u32> = newest.values().map(|(_, uid)| *uid).collect();
    let snippets = previews(s, ask, mailbox, &tops)?;
    let all: Vec<u32> = rows.iter().map(|r| r.uid).collect();
    let with_files = search(s, &format!("UID {}", uid_set(&all)), "has:attachment")?;
    for r in rows.iter_mut() {
        r.snippet = snippets.get(&r.uid).cloned().unwrap_or_default();
        r.attachments = with_files.contains(&r.uid);
        // Five more Gmail searches per page would name every row's
        // category; the listed one is known.
        r.category = ask.category.to_owned();
    }
    Ok(())
}

/// The messages' snippets from their first bytes, fetched on this
/// session and up to `PARALLEL - 1` more when the pool has them free
/// (Gmail serves partial bodies slowly, one by one).
fn previews(s: &mut Session, ask: &Ask, mailbox: &str, uids: &[u32]) -> Result<HashMap<u32, String>> {
    let mut extra = pool::extra(ask.account, ask.me, (PARALLEL - 1).min(uids.len().saturating_sub(1)));
    let size = uids.len().div_ceil(extra.len() + 1).max(1);
    let mut chunks: Vec<&[u32]> = uids.chunks(size).collect();
    let mine = if chunks.is_empty() { &[][..] } else { chunks.remove(0) };
    pool::give_back(ask.account, extra.split_off(chunks.len().min(extra.len())));
    std::thread::scope(|scope| {
        let jobs: Vec<_> = extra
            .into_iter()
            .zip(chunks)
            .map(|(mut held, chunk)| {
                scope.spawn(move || {
                    held.session.examine(mailbox).map_err(failure)?;
                    let fetched = fetch(&mut held.session, chunk, PREVIEW)?;
                    pool::give_back(ask.account, vec![held]);
                    Ok(fetched)
                })
            })
            .collect();
        let mut out: HashMap<u32, String> =
            fetch(s, mine, PREVIEW)?.iter().map(|f| (f.uid, mime::preview(&f.body))).collect();
        for job in jobs {
            let fetched: Result<Vec<_>> =
                job.join().unwrap_or_else(|_| Err(anyhow::anyhow!("a preview fetch failed")));
            out.extend(fetched?.iter().map(|f| (f.uid, mime::preview(&f.body))));
        }
        Ok(out)
    })
}
