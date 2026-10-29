//! `boxes` over IMAP: each role's and label's message and unread counts
//! (one LIST-STATUS, else STATUS per mailbox), an inbox category's unread
//! count, and the `unread` event's counts.

use std::collections::HashMap;

use anyhow::Result;

use super::cmd::count;
use super::folders::Folders;
use super::{Session, failure};
use crate::model::{MailBox, ROLES, category_term, role_name};
use crate::rules::{Notify, Watch};

/// Wire name to (messages, unseen).
fn statuses(s: &mut Session, folders: &Folders) -> Result<HashMap<String, (u32, u32)>> {
    if let Ok(names) = s.list_status(Some(""), Some("*"), "(MESSAGES UNSEEN)") {
        let found: HashMap<String, (u32, u32)> = names
            .iter()
            .filter_map(|(name, status)| {
                let status = status.as_ref()?;
                Some((name.name().to_owned(), (status.exists, status.unseen.unwrap_or(0))))
            })
            .collect();
        if !found.is_empty() {
            return Ok(found);
        }
    }
    let wires = folders.roles.values().chain(folders.labels.iter().map(|(_, w)| w));
    let mut found = HashMap::new();
    for wire in wires {
        let status = s.status(wire, "(MESSAGES UNSEEN)").map_err(failure)?;
        found.insert(wire.clone(), (status.exists, status.unseen.unwrap_or(0)));
    }
    Ok(found)
}

/// The roles Gmail has, then the labels, with their counts.
pub fn boxes(s: &mut Session, folders: &Folders, account: &str) -> Result<Vec<MailBox>> {
    let status = statuses(s, folders)?;
    let make = |id: String, name: String, role: &str, wire: &str| {
        let (total, unread) = status.get(wire).copied().unwrap_or_default();
        MailBox { id, account: account.to_owned(), name, role: role.to_owned(), unread, total }
    };
    let mut list: Vec<MailBox> = ROLES
        .iter()
        .filter_map(|role| Some(make(role.to_string(), role_name(role), role, folders.roles.get(*role)?)))
        .collect();
    list.extend(
        folders.labels.iter().map(|(name, wire)| make(format!("label:{name}"), name.clone(), "label", wire)),
    );
    Ok(list)
}

/// The unread messages of one category (the INBOX is examined).
pub fn category_unread(s: &mut Session, category: &str) -> Result<u32> {
    count(s, "UNSEEN", &category_term(category))
}

/// `(watched, inbox)`: the unread INBOX messages the settings watch, and
/// all of them.
pub fn unread(s: &mut Session, notify: &Notify) -> Result<(u32, u32)> {
    s.examine("INBOX").map_err(failure)?;
    let inbox = count(s, "UNSEEN", "")?;
    let watched = match (notify.watch(), notify.unread_query()) {
        (Watch::Rules(_), Some(query)) => count(s, "", &query)?,
        (Watch::Everything, _) => inbox,
        _ => 0,
    };
    Ok((watched, inbox))
}
