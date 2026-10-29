//! The account's mailboxes from LIST: the roles by SPECIAL-USE attribute
//! (Gmail localizes their names), user labels, and modified UTF-7 names
//! (RFC 3501) decoded for display and encoded for new labels.

use std::collections::HashMap;

use anyhow::Result;
use base64::Engine;
use base64::engine::general_purpose::STANDARD_NO_PAD;
use imap_proto::types::NameAttribute;

use super::{Session, failure};
use crate::proto::Failure;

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

/// Modified UTF-7 to text: `&...-` runs are base64 (`,` for `/`) UTF-16.
pub fn decode(wire: &str) -> String {
    let mut out = String::new();
    let mut rest = wire;
    while let Some(start) = rest.find('&') {
        out.push_str(&rest[..start]);
        let tail = &rest[start + 1..];
        let end = tail.find('-').unwrap_or(tail.len());
        let run = &tail[..end];
        if run.is_empty() {
            out.push('&');
        } else {
            let bytes = STANDARD_NO_PAD.decode(run.replace(',', "/")).unwrap_or_default();
            let units: Vec<u16> = bytes.as_chunks::<2>().0.iter().map(|p| u16::from_be_bytes(*p)).collect();
            out.push_str(&String::from_utf16_lossy(&units));
        }
        rest = tail.get(end + 1..).unwrap_or_default();
    }
    out.push_str(rest);
    out
}

/// Text to modified UTF-7.
pub fn encode(text: &str) -> String {
    let mut out = String::new();
    let mut run: Vec<u16> = Vec::new();
    let flush = |run: &mut Vec<u16>, out: &mut String| {
        if !run.is_empty() {
            let bytes: Vec<u8> = run.iter().flat_map(|u| u.to_be_bytes()).collect();
            out.push('&');
            out.push_str(&STANDARD_NO_PAD.encode(bytes).replace('/', ","));
            out.push('-');
            run.clear();
        }
    };
    for c in text.chars() {
        if (' '..='~').contains(&c) {
            flush(&mut run, &mut out);
            if c == '&' {
                out.push_str("&-");
            } else {
                out.push(c);
            }
        } else {
            run.extend(c.encode_utf16(&mut [0; 2]).iter());
        }
    }
    flush(&mut run, &mut out);
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn modified_utf7_round_trips() {
        assert_eq!(decode("[Gmail]/Todos os e-mails"), "[Gmail]/Todos os e-mails");
        assert_eq!(decode("Fam&AO0-lia"), "Família");
        assert_eq!(decode("A &- B"), "A & B");
        assert_eq!(decode("&ZeVnLIqe-"), "日本語");
        for text in ["Família", "A & B", "日本語/Ação", "plain"] {
            assert_eq!(decode(&encode(text)), text);
        }
        assert_eq!(encode("Família"), "Fam&AO0-lia");
    }
}
