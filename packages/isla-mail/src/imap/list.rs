//! `list` over IMAP: the box's matching UIDs scanned newest first for
//! `limit + 1` distinct threads (X-GM-THRID), every matching message of
//! those threads fetched, rows grouped and paged (threads.rs), then the
//! page's rows given a snippet, attachments and the listed category.

use std::collections::{HashMap, HashSet};

use anyhow::Result;

use super::cmd::{fetch, search, uid_set};
use super::folders::{Folders, decode};
use super::{Session, failure, pool};
use crate::mime;
use crate::model::{Row, Thread, category_term};
use crate::threads::{candidates, group, page};

/// UIDs whose thread ids one FETCH asks for while scanning.
const SCAN: usize = 300;
/// Sessions the page's snippets are fetched on at once.
const PARALLEL: usize = 4;
const ROW: &str =
    "(UID FLAGS X-GM-THRID X-GM-MSGID X-GM-LABELS INTERNALDATE BODY.PEEK[HEADER.FIELDS (FROM SUBJECT)])";
/// The MIME headers and the first bytes of the body, enough for a
/// snippet (all the headers can fill those bytes on their own).
pub const PREVIEW: &str = "(UID BODY.PEEK[HEADER.FIELDS (MIME-VERSION CONTENT-TYPE CONTENT-TRANSFER-ENCODING)] BODY.PEEK[TEXT]<0.8192>)";

pub struct Ask<'a> {
    pub account: &'a str,
    pub me: &'a str,
    pub box_id: &'a str,
    pub category: &'a str,
    pub query: &'a str,
    pub cursor: &'a str,
    pub limit: usize,
}

/// The Gmail search of a category and a query, ANDed.
pub fn gmail(category: &str, query: &str) -> String {
    match (category.trim(), query.trim()) {
        ("", q) => q.to_owned(),
        (c, "") => category_term(c),
        (c, q) => format!("{} ({q})", category_term(c)),
    }
}

pub fn list(s: &mut Session, folders: &Folders, ask: &Ask) -> Result<(Vec<Thread>, String, bool)> {
    let mailbox = folders.mailbox(ask.box_id)?;
    s.examine(&mailbox).map_err(failure)?;
    let raw = gmail(ask.category, ask.query);
    let below = ask.cursor.parse::<u32>().ok();
    let uids: Vec<u32> = search(s, "", &raw)?.into_iter().filter(|u| below.is_none_or(|c| *u <= c)).collect();
    let mut scan = Scan { uids, done: 0, pairs: Vec::new() };
    let (mut want, mut rows) = (ask.limit + 1, Vec::new());
    for _ in 0..4 {
        scan.more(s, ask.cursor, want)?;
        let threads = candidates(&scan.pairs, ask.cursor, want);
        rows = rows_of(s, &threads, &raw)?;
        // Threads whose newest message is above the cursor were listed
        // on an earlier page: look further for as many.
        let shown =
            group(&rows, ask.account, ask.me).iter().filter(|g| below.is_some_and(|c| g.top > c)).count();
        if threads.len() - shown > ask.limit || scan.done == scan.uids.len() || shown == 0 {
            break;
        }
        want += shown;
    }
    let (picked, _, _) = page(group(&rows, ask.account, ask.me), ask.cursor, ask.limit);
    let ids: HashSet<&str> = picked.iter().map(|t| t.id.as_str()).collect();
    let (mut page_rows, rest): (Vec<Row>, Vec<Row>) =
        rows.into_iter().partition(|r| ids.contains(r.thread.as_str()));
    decorate(s, &mailbox, &mut page_rows, ask)?;
    page_rows.extend(rest);
    Ok(page(group(&page_rows, ask.account, ask.me), ask.cursor, ask.limit))
}

/// The box's matching UIDs, newest first, and the thread of each one
/// scanned so far.
struct Scan {
    uids: Vec<u32>,
    done: usize,
    pairs: Vec<(u32, String)>,
}

impl Scan {
    /// Scans on until `want` threads are known or every UID is scanned.
    fn more(&mut self, s: &mut Session, cursor: &str, want: usize) -> Result<()> {
        while self.done < self.uids.len() && candidates(&self.pairs, cursor, want).len() < want {
            let end = (self.done + SCAN).min(self.uids.len());
            let mut got: Vec<(u32, String)> = fetch(s, &self.uids[self.done..end], "(UID X-GM-THRID)")?
                .into_iter()
                .map(|f| (f.uid, f.thread.to_string()))
                .collect();
            got.sort_by_key(|p| std::cmp::Reverse(p.0));
            self.pairs.extend(got);
            self.done = end;
        }
        Ok(())
    }
}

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
fn rows_of(s: &mut Session, threads: &[String], raw: &str) -> Result<Vec<Row>> {
    if threads.is_empty() {
        return Ok(Vec::new());
    }
    let uids = search(s, &any_thread(threads), raw)?;
    Ok(fetch(s, &uids, ROW)?.iter().map(row).collect())
}

pub fn row(f: &super::cmd::Fetched) -> Row {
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
fn decorate(s: &mut Session, mailbox: &str, rows: &mut [Row], ask: &Ask) -> Result<()> {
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
