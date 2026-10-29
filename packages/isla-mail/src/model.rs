//! The data the helper reports (PROTOCOL.md, "Data"): accounts, boxes,
//! people, threads and messages, with the protocol's camelCase names.

use serde::{Deserialize, Serialize};

/// One GOA Google account.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Account {
    pub id: String,
    pub email: String,
    /// "google" (gmail.com, googlemail.com) or "workspace".
    pub kind: String,
    #[serde(default = "yes")]
    pub mail_enabled: bool,
    #[serde(default)]
    pub attention: bool,
    /// ok | reauth | mailOff | offline | error
    #[serde(default)]
    pub state: String,
    #[serde(default)]
    pub reason: String,
    #[serde(default)]
    pub synced_at: i64,
}

fn yes() -> bool {
    true
}

#[derive(Clone, Debug, Default, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct Person {
    #[serde(default)]
    pub name: String,
    #[serde(default)]
    pub email: String,
}

impl Person {
    pub fn new(name: &str, email: &str) -> Self {
        Person { name: name.to_owned(), email: email.to_owned() }
    }

    /// `Name <email>`, or the bare address without a name.
    pub fn display(&self) -> String {
        if self.name.is_empty() { self.email.clone() } else { format!("{} <{}>", self.name, self.email) }
    }
}

/// A mailbox the island lists: a role (`inbox`, `sent`...) or a user label.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
pub struct MailBox {
    pub id: String,
    pub account: String,
    pub name: String,
    pub role: String,
    pub unread: u32,
    pub total: u32,
}

/// One message as the list sees it, before grouping into threads.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Row {
    pub uid: u32,
    pub thread: String,
    pub id: String,
    pub from: Person,
    pub subject: String,
    pub snippet: String,
    pub date: i64,
    pub unread: bool,
    pub starred: bool,
    pub important: bool,
    pub attachments: bool,
    pub labels: Vec<String>,
    pub category: String,
}

/// A row of the list: the messages of one thread in the listed box.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
pub struct Thread {
    pub id: String,
    pub account: String,
    pub subject: String,
    pub snippet: String,
    pub people: Vec<Person>,
    pub count: u32,
    pub unread: bool,
    pub starred: bool,
    pub important: bool,
    pub attachments: bool,
    pub date: i64,
    pub labels: Vec<String>,
    pub category: String,
}

#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
pub struct Attachment {
    pub index: usize,
    pub name: String,
    pub mime: String,
    pub size: usize,
    pub inline: bool,
}

#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Message {
    pub id: String,
    pub thread: String,
    pub account: String,
    pub from: Person,
    pub to: Vec<Person>,
    pub cc: Vec<Person>,
    pub reply_to: Vec<Person>,
    pub date: i64,
    pub subject: String,
    pub unread: bool,
    pub starred: bool,
    pub snippet: String,
    pub text: String,
    pub html: String,
    pub remote_images: bool,
    pub attachments: Vec<Attachment>,
    pub unsubscribe: String,
}

/// The box roles, in the order `boxes` lists them (user labels follow).
pub const ROLES: &[&str] = &["inbox", "starred", "important", "sent", "drafts", "spam", "trash", "all"];

/// The inbox categories, as `list`'s `category` and Gmail's `category:`.
pub const CATEGORIES: &[&str] = &["primary", "social", "promotions", "updates", "forums"];

/// Gmail's search term for a category: Primary is `category:personal`,
/// which (unlike `category:primary`) also matches with the tabs off.
pub fn category_term(category: &str) -> String {
    let category = category.trim().to_ascii_lowercase();
    let name = if category == "primary" { "personal" } else { category.as_str() };
    format!("category:{name}")
}

/// A box's display name: the role's English name or the label.
pub fn role_name(id: &str) -> String {
    let names = [
        ("inbox", "Inbox"),
        ("starred", "Starred"),
        ("important", "Important"),
        ("sent", "Sent"),
        ("drafts", "Drafts"),
        ("spam", "Spam"),
        ("trash", "Trash"),
        ("all", "All Mail"),
    ];
    names
        .iter()
        .find(|(r, _)| *r == id)
        .map_or_else(|| id.trim_start_matches("label:").to_owned(), |(_, n)| n.to_string())
}

/// The people seen (`me` left out) matching `needle` by name or address,
/// most seen first, 8 at most.
pub fn rank_people<'a>(people: impl IntoIterator<Item = &'a Person>, me: &str, needle: &str) -> Vec<Person> {
    let needle = needle.to_lowercase();
    let mut seen: Vec<(Person, usize)> = Vec::new();
    for person in people {
        if person.email.is_empty() || person.email.eq_ignore_ascii_case(me) {
            continue;
        }
        match seen.iter_mut().find(|(p, _)| p.email.eq_ignore_ascii_case(&person.email)) {
            Some((_, n)) => *n += 1,
            None => seen.push((person.clone(), 1)),
        }
    }
    seen.retain(|(p, _)| p.name.to_lowercase().contains(&needle) || p.email.to_lowercase().contains(&needle));
    seen.sort_by(|a, b| b.1.cmp(&a.1).then_with(|| a.0.email.cmp(&b.0.email)));
    seen.into_iter().take(8).map(|(p, _)| p).collect()
}

/// The snippet a body gives: whitespace collapsed, at most 200 characters.
pub fn snippet(text: &str) -> String {
    let mut out = String::new();
    for word in text.split_whitespace() {
        if word.starts_with('>') {
            continue;
        }
        if !out.is_empty() {
            out.push(' ');
        }
        out.push_str(word);
        if out.chars().count() >= 200 {
            return out.chars().take(200).collect();
        }
    }
    out
}
