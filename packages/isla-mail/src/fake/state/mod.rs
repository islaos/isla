//! Fake mode's world: the accounts, their labels and every message, and
//! what each message looks like to `list`, `thread` and the rules.

mod mail;

use std::collections::HashMap;

use anyhow::Result;

use crate::model::{Account, Person, ROLES};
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
