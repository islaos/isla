//! Fake mode's reads: accounts, boxes, the list, a thread, contacts and
//! refresh, from the in-memory state.

use std::collections::HashMap;

use super::state::State;
use super::{Out, Reply, query};
use crate::model::{CATEGORIES, MailBox, ROLES, Row, rank_people, role_name};
use crate::proto::{Req, fail};
use crate::threads::{group, page};
use serde_json::{Value, json};

pub fn accounts(s: &mut State, _req: &Req) -> Reply {
    Ok(Out::new(json!(s.accounts)))
}

pub fn open_panel(_s: &mut State, _req: &Req) -> Reply {
    Ok(Out::new(json!({})))
}

pub fn boxes(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    s.usable(&account)?;
    let mine: Vec<_> = s.mails.iter().filter(|m| m.account == account).collect();
    let list: Vec<MailBox> = s
        .box_ids(&account)
        .into_iter()
        .map(|id| {
            let inside: Vec<_> = mine.iter().filter(|m| m.in_box(&id)).collect();
            MailBox {
                account: account.clone(),
                name: role_name(&id),
                role: if ROLES.contains(&id.as_str()) { id.clone() } else { "label".into() },
                unread: inside.iter().filter(|m| m.unread).count() as u32,
                total: inside.len() as u32,
                id,
            }
        })
        .collect();
    let categories: HashMap<&str, usize> = CATEGORIES
        .iter()
        .map(|c| (*c, mine.iter().filter(|m| m.in_box("inbox") && m.unread && m.category == *c).count()))
        .collect();
    Ok(Out::new(json!({ "boxes": list, "categories": categories })))
}

pub fn list(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    let me = s.usable(&account)?.email.clone();
    let id = req.str("box")?;
    s.check_box(&account, &id)?;
    let (category, search, cursor) = (req.text("category"), req.text("query"), req.text("cursor"));
    let limit = req.u64("limit", 50).clamp(1, 500) as usize;
    let rows: Vec<Row> = s
        .mails
        .iter()
        .filter(|m| m.account == account && m.in_box(&id))
        .filter(|m| category.is_empty() || m.category == category)
        .filter(|m| query::matches(m, &search))
        .map(|m| m.row())
        .collect();
    let (threads, next, more) = page(group(&rows, &account, &me), &cursor, limit);
    let result = json!({ "threads": threads, "cursor": next, "more": more });
    let mut out = Out::new(result.clone());
    if s.delay_ms > 0 && cursor.is_empty() {
        let mut cached = result;
        cached["cached"] = true.into();
        out.part = Some(cached);
    }
    Ok(out)
}

pub fn thread(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    let me = s.usable(&account)?.email.clone();
    // `id` is the request's own: the thread comes as `thread`.
    let id = req.str("thread")?;
    let images = req.bool("images", false);
    let mut mails: Vec<_> = s.mails.iter().filter(|m| m.account == account && m.thread == id).collect();
    if mails.is_empty() {
        return fail("notFound", format!("no thread `{id}`"));
    }
    mails.sort_by_key(|m| (m.date, m.uid));
    let rows: Vec<Row> = mails.iter().map(|m| m.row()).collect();
    let row = group(&rows, &account, &me).remove(0).thread;
    let messages: Vec<_> = mails.iter().map(|m| m.parsed(images).message).collect();
    Ok(Out::new(json!({ "thread": row, "messages": messages })))
}

pub fn contacts(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    let me = s.usable(&account)?.email.clone();
    let needle = req.text("query").to_lowercase();
    let people = s
        .mails
        .iter()
        .filter(|m| m.account == account)
        .flat_map(|m| std::iter::once(&m.from).chain(&m.to).chain(&m.cc));
    Ok(Out::new(json!(rank_people(people, &me, &needle))))
}

pub fn refresh(s: &mut State, req: &Req) -> Reply {
    let only = req.text("account");
    let mut out = Out::new(json!({}));
    for account in s.accounts.clone().iter().filter(|a| only.is_empty() || a.id == only) {
        if s.usable(&account.id).is_err() {
            continue;
        }
        out = out.event("changed", json!({ "account": account.id, "boxes": s.box_ids(&account.id) }));
        out = out.event("unread", unread(s, &account.id));
    }
    Ok(out)
}

/// The `unread` event's fields for an account.
pub fn unread(s: &State, account: &str) -> Value {
    let inbox: Vec<_> =
        s.mails.iter().filter(|m| m.account == account && m.in_box("inbox") && m.unread).collect();
    let watched = inbox.iter().filter(|m| s.notify.verdict(|q| query::matches(m, q)).is_some()).count();
    json!({ "account": account, "watched": watched, "inbox": inbox.len() })
}
