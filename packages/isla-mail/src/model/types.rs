//! The protocol's data types: accounts, boxes, people, threads and messages.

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
