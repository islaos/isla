//! `list` over IMAP: the box's matching UIDs scanned newest first for
//! `limit + 1` distinct threads (X-GM-THRID), every matching message of
//! those threads fetched, rows grouped and paged (threads.rs), then the
//! page's rows given a snippet, attachments and the listed category.

use std::collections::HashSet;

use anyhow::Result;

use super::cmd::search;
use super::folders::Folders;
use super::{Session, failure};
use crate::model::{Row, Thread, category_term};
use crate::threads::{candidates, group, page};
use rows::{decorate, rows_of};
use scan::Scan;

mod rows;
mod scan;

pub use rows::{PREVIEW, any_thread, row};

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
