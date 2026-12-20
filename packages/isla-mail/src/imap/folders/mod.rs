//! The account's mailboxes from LIST: the roles by SPECIAL-USE attribute
//! (Gmail localizes their names), user labels, and modified UTF-7 names
//! (RFC 3501) decoded for display and encoded for new labels.

use std::collections::HashMap;

use anyhow::Result;
use imap_proto::types::NameAttribute;

use super::{Session, failure};
use crate::proto::Failure;

mod utf7;

#[derive(Clone, Debug, Default)]
pub struct Folders {
    /// Role (`inbox`, `sent`...) to its mailbox's wire name.
    pub roles: HashMap<String, String>,
    /// User labels: (display name, wire name), by display name.
    pub labels: Vec<(String, String)>,
}

impl Folders {
    /// A box id's mailbox: a role's, or `label:<name>`'s.
    pub fn mailbox(&self, id: &str) -> Result<String, Failure> {
        let found = match id.strip_prefix("label:") {
            Some(label) => self.labels.iter().find(|(name, _)| name == label).map(|(_, wire)| wire.clone()),
            None => self.roles.get(id).cloned(),
        };
        found.ok_or_else(|| Failure::new("notFound", format!("no box `{id}`")))
    }

    /// A label's wire name, encoded when Gmail does not know it yet.
    pub fn label_wire(&self, name: &str) -> String {
        self.labels.iter().find(|(n, _)| n == name).map_or_else(|| encode(name), |(_, wire)| wire.clone())
    }
}

fn role(attributes: &[NameAttribute]) -> Option<&'static str> {
    attributes.iter().find_map(|a| match a {
        NameAttribute::All => Some("all"),
        NameAttribute::Sent => Some("sent"),
        NameAttribute::Drafts => Some("drafts"),
        NameAttribute::Junk => Some("spam"),
        NameAttribute::Trash => Some("trash"),
        NameAttribute::Flagged => Some("starred"),
        NameAttribute::Extension(e) if e.eq_ignore_ascii_case("\\Important") => Some("important"),
        _ => None,
    })
}

pub fn discover(s: &mut Session) -> Result<Folders> {
    let names = s.list(Some(""), Some("*")).map_err(failure)?;
    let mut folders = Folders::default();
    folders.roles.insert("inbox".into(), "INBOX".into());
    // Gmail's system folder ("[Gmail]/", "[Google Mail]/"), whose
    // children are roles, not labels.
    let mut system = String::new();
    let mut others = Vec::new();
    for name in names.iter() {
        if let Some(role) = role(name.attributes()) {
            if let Some((parent, _)) = name.name().rsplit_once(name.delimiter().unwrap_or("/")) {
                system = format!("{parent}{}", name.delimiter().unwrap_or("/"));
            }
            folders.roles.insert(role.into(), name.name().to_owned());
        } else if !name.attributes().contains(&NameAttribute::NoSelect) && name.name() != "INBOX" {
            others.push(name.name().to_owned());
        }
    }
    for wire in others {
        if system.is_empty() || !wire.starts_with(&system) {
            folders.labels.push((decode(&wire), wire));
        }
    }
    folders.labels.sort_by_key(|(name, _)| name.to_lowercase());
    Ok(folders)
}

pub use utf7::{decode, encode};
