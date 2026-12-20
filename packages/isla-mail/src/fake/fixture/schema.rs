//! The fixture file's JSON shape.

use serde::Deserialize;

use crate::model::{Account, Person};

#[derive(Deserialize)]
pub(super) struct Root {
    pub accounts: Vec<Account>,
    #[serde(default)]
    pub labels: std::collections::HashMap<String, Vec<String>>,
    pub threads: Vec<FixtureThread>,
}

#[derive(Deserialize)]
pub(super) struct FixtureThread {
    pub account: String,
    #[serde(default)]
    pub category: String,
    #[serde(default)]
    pub labels: Vec<String>,
    #[serde(default)]
    pub important: bool,
    #[serde(default)]
    pub spam: bool,
    #[serde(default)]
    pub trash: bool,
    pub messages: Vec<FixtureMessage>,
}

#[derive(Deserialize)]
pub(super) struct FixtureMessage {
    pub from: Person,
    pub ago: i64,
    pub text: String,
    #[serde(default)]
    pub to: Vec<Person>,
    #[serde(default)]
    pub cc: Vec<Person>,
    #[serde(default)]
    pub subject: Option<String>,
    #[serde(default)]
    pub html: String,
    #[serde(default)]
    pub unread: bool,
    #[serde(default)]
    pub starred: bool,
    #[serde(default)]
    pub attachments: Vec<FixtureFile>,
    #[serde(default)]
    pub unsubscribe: String,
}

#[derive(Deserialize)]
pub(super) struct FixtureFile {
    pub name: String,
    pub mime: String,
    pub size: usize,
    #[serde(default)]
    pub inline: bool,
    #[serde(default)]
    pub cid: String,
    #[serde(default)]
    pub data: String,
}
