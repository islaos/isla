//! Messages grouped into list rows (one per Gmail thread, newest first)
//! and the list's paging, shared by real and fake mode. A cursor is the
//! highest UID the next page considers: a thread whose newest message in
//! the box lies above it was on an earlier page.

use std::collections::HashMap;

use crate::model::{Person, Row, Thread};

/// Most people a row names.
const PEOPLE: usize = 3;

/// A row with the UID of its newest message, which orders the list.
pub struct Grouped {
    pub top: u32,
    pub thread: Thread,
}

/// `rows` grouped by thread, newest thread first. `me` is the account's
/// address: its messages show as the person "me".
pub fn group(rows: &[Row], account: &str, me: &str) -> Vec<Grouped> {
    let mut by_thread: HashMap<&str, Vec<&Row>> = HashMap::new();
    for row in rows {
        by_thread.entry(row.thread.as_str()).or_default().push(row);
    }
    let mut out: Vec<Grouped> = by_thread
        .into_values()
        .map(|mut rows| {
            rows.sort_by_key(|r| (std::cmp::Reverse(r.date), std::cmp::Reverse(r.uid)));
            Grouped { top: rows.iter().map(|r| r.uid).max().unwrap_or(0), thread: thread(&rows, account, me) }
        })
        .collect();
    out.sort_by_key(|g| std::cmp::Reverse(g.top));
    out
}

/// One thread's row from its messages, newest first.
fn thread(rows: &[&Row], account: &str, me: &str) -> Thread {
    let newest = rows[0];
    let oldest = rows[rows.len() - 1];
    let mut people: Vec<Person> = Vec::new();
    for row in rows {
        let person = person(&row.from, me);
        if people.len() < PEOPLE && !people.iter().any(|p| p.email.eq_ignore_ascii_case(&person.email)) {
            people.push(person);
        }
    }
    let mut labels: Vec<String> = rows.iter().flat_map(|r| r.labels.iter().cloned()).collect();
    labels.sort();
    labels.dedup();
    let subject = if oldest.subject.is_empty() { newest.subject.clone() } else { oldest.subject.clone() };
    Thread {
        id: newest.thread.clone(),
        account: account.to_owned(),
        subject,
        snippet: newest.snippet.clone(),
        people,
        count: rows.len() as u32,
        unread: rows.iter().any(|r| r.unread),
        starred: rows.iter().any(|r| r.starred),
        important: rows.iter().any(|r| r.important),
        attachments: rows.iter().any(|r| r.attachments),
        date: newest.date,
        labels,
        category: rows.iter().map(|r| r.category.clone()).find(|c| !c.is_empty()).unwrap_or_default(),
    }
}

/// The account's own messages show as `{"name": "me"}`.
pub fn person(from: &Person, me: &str) -> Person {
    if !me.is_empty() && from.email.eq_ignore_ascii_case(me) {
        Person { name: "me".into(), email: from.email.clone() }
    } else {
        from.clone()
    }
}

/// One page of `grouped` (newest first) below `cursor` ("" for the
/// first): the threads, the next cursor ("" when none) and whether more
/// exist. A real page holds `limit + 1` candidate threads, so the extra
/// one tells that more exist.
pub fn page(grouped: Vec<Grouped>, cursor: &str, limit: usize) -> (Vec<Thread>, String, bool) {
    let below = cursor.parse::<u32>().ok();
    let mut fresh = grouped.into_iter().filter(|g| below.is_none_or(|c| g.top <= c));
    let threads: Vec<Thread> = fresh.by_ref().take(limit).map(|g| g.thread).collect();
    match fresh.next() {
        Some(next) => (threads, next.top.to_string(), true),
        None => (threads, String::new(), false),
    }
}

/// The first `want` distinct threads of `pairs` ((uid, thread), newest
/// first), skipping UIDs above the cursor.
pub fn candidates(pairs: &[(u32, String)], cursor: &str, want: usize) -> Vec<String> {
    let below = cursor.parse::<u32>().ok();
    let mut out: Vec<String> = Vec::new();
    for (uid, thread) in pairs {
        if below.is_some_and(|c| *uid > c) || out.contains(thread) {
            continue;
        }
        out.push(thread.clone());
        if out.len() == want {
            break;
        }
    }
    out
}

#[cfg(test)]
mod tests;
