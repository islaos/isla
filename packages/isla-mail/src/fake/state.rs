//! Fake mode's world: the accounts, their labels and every message, and
//! what each message looks like to `list`, `thread` and the rules.

use std::collections::HashMap;

use anyhow::Result;
use base64::Engine;

use crate::mime::{Parsed, html};
use crate::model::{Account, Attachment, Message, Person, ROLES, Row, snippet};
use crate::proto::{Failure, fail};
use crate::rules::Notify;

/// One attachment of a fixture message; `data` (base64) is optional.
#[derive(Clone, Debug, Default)]
pub struct File {
    pub name: String,
    pub mime: String,
    pub size: usize,
    pub inline: bool,
    pub cid: String,
    pub data: String,
}

#[derive(Clone, Debug, Default)]
pub struct Mail {
    pub uid: u32,
    pub id: String,
    pub thread: String,
    pub account: String,
    pub from: Person,
    pub to: Vec<Person>,
    pub cc: Vec<Person>,
    pub date: i64,
    pub subject: String,
    pub text: String,
    pub html: String,
    pub unread: bool,
    pub starred: bool,
    pub important: bool,
    /// `inbox`, `sent`, `drafts` and user labels.
    pub labels: Vec<String>,
    pub trash: bool,
    pub spam: bool,
    pub category: String,
    pub files: Vec<File>,
    pub unsubscribe: String,
}

#[derive(Default)]
pub struct State {
    pub accounts: Vec<Account>,
    pub labels: HashMap<String, Vec<String>>,
    pub mails: Vec<Mail>,
    pub notify: Notify,
    pub next_uid: u32,
    pub delay_ms: u64,
}

impl Mail {
    /// Whether it shows in box `id` (a role or `label:<name>`).
    pub fn in_box(&self, id: &str) -> bool {
        let live = !self.trash && !self.spam;
        match id {
            "inbox" => live && self.has("inbox"),
            "starred" => live && self.starred,
            "important" => live && self.important,
            "sent" => live && self.has("sent"),
            "drafts" => live && self.has("drafts"),
            "spam" => self.spam && !self.trash,
            "trash" => self.trash,
            "all" => live && !self.has("drafts"),
            other => live && other.strip_prefix("label:").is_some_and(|l| self.has(l)),
        }
    }

    pub fn has(&self, label: &str) -> bool {
        self.labels.iter().any(|l| l == label)
    }

    pub fn user_labels(&self) -> Vec<String> {
        self.labels.iter().filter(|l| !matches!(l.as_str(), "inbox" | "sent" | "drafts")).cloned().collect()
    }

    pub fn row(&self) -> Row {
        Row {
            uid: self.uid,
            thread: self.thread.clone(),
            id: self.id.clone(),
            from: self.from.clone(),
            subject: self.subject.clone(),
            snippet: snippet(&self.text),
            date: self.date,
            unread: self.unread,
            starred: self.starred,
            important: self.important,
            attachments: self.files.iter().any(|f| !f.inline),
            labels: self.user_labels(),
            category: self.category.clone(),
        }
    }

    /// Its bytes: the fixture's data, else a small stand-in of its type.
    pub fn bytes(file: &File) -> Vec<u8> {
        if let Ok(bytes) = base64::engine::general_purpose::STANDARD.decode(&file.data) {
            return bytes;
        }
        match file.mime.as_str() {
            "application/pdf" => {
                b"%PDF-1.4\n1 0 obj<</Type/Catalog>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n".to_vec()
            }
            _ => format!("Isla Mail fake attachment: {}\n", file.name).into_bytes(),
        }
    }

    /// As `thread` shows it, its HTML through the real sanitizer.
    pub fn parsed(&self, images: bool) -> Parsed {
        let cids: HashMap<String, String> = self
            .files
            .iter()
            .filter(|f| !f.cid.is_empty() && !f.data.is_empty())
            .map(|f| (f.cid.clone(), format!("data:{};base64,{}", f.mime, f.data)))
            .collect();
        let (html, remote_images) = if self.html.is_empty() {
            (String::new(), false)
        } else {
            html::sanitize(&self.html, images, &cids)
        };
        let attachments = self
            .files
            .iter()
            .enumerate()
            .map(|(index, f)| Attachment {
                index,
                name: f.name.clone(),
                mime: f.mime.clone(),
                size: f.size,
                inline: f.inline,
            })
            .collect();
        let message = Message {
            id: self.id.clone(),
            thread: self.thread.clone(),
            account: self.account.clone(),
            from: self.from.clone(),
            to: self.to.clone(),
            cc: self.cc.clone(),
            reply_to: Vec::new(),
            date: self.date,
            subject: self.subject.clone(),
            unread: self.unread,
            starred: self.starred,
            snippet: snippet(&self.text),
            text: self.text.clone(),
            html,
            remote_images,
            attachments,
            unsubscribe: self.unsubscribe.clone(),
        };
        let files = self.files.iter().map(Mail::bytes).collect();
        Parsed { message, files, message_id: format!("<{}@fake.isla>", self.id), references: Vec::new() }
    }
}

impl State {
    /// The account if requests may use it; its forced state's error otherwise.
    pub fn usable(&self, id: &str) -> Result<&Account> {
        let Some(account) = self.accounts.iter().find(|a| a.id == id) else {
            return fail("notFound", format!("no account `{id}`"));
        };
        match account.state.as_str() {
            "reauth" => fail("reauth", "the account needs a new sign in"),
            "mailOff" => fail("mailOff", "Mail is off for this account in Online Accounts"),
            "offline" => fail("offline", "no network"),
            "error" => fail("imap", "the account failed"),
            _ => Ok(account),
        }
    }

    pub fn me(&self, account: &str) -> String {
        self.accounts.iter().find(|a| a.id == account).map(|a| a.email.clone()).unwrap_or_default()
    }

    /// Every box id of an account: the roles, then its labels.
    pub fn box_ids(&self, account: &str) -> Vec<String> {
        let labels = self.labels.get(account).cloned().unwrap_or_default();
        ROLES.iter().map(|r| r.to_string()).chain(labels.iter().map(|l| format!("label:{l}"))).collect()
    }

    pub fn check_box(&self, account: &str, id: &str) -> Result<()> {
        if self.box_ids(account).iter().any(|b| b == id) {
            Ok(())
        } else {
            Err(Failure::new("notFound", format!("no box `{id}`")).into())
        }
    }

    pub fn next_uid(&mut self) -> u32 {
        self.next_uid += 1;
        self.next_uid
    }

    /// A Gmail-like id for a message (or thread) made at run time.
    pub fn new_id(uid: u32) -> String {
        (1_800_000_000_000_000_000u64 + u64::from(uid)).to_string()
    }
}
