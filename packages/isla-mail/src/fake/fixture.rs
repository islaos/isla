//! The fake mode's fixture (`ISLA_MAIL_FIXTURE`): accounts, labels and
//! threads whose messages say how many minutes `ago` they arrived, placed
//! back from now. A message from the account itself is filed in Sent.

use anyhow::{Context, Result};
use serde::Deserialize;

use super::state::{File, Mail, State};
use crate::model::{Account, Person};

#[derive(Deserialize)]
struct Root {
    accounts: Vec<Account>,
    #[serde(default)]
    labels: std::collections::HashMap<String, Vec<String>>,
    threads: Vec<FixtureThread>,
}

#[derive(Deserialize)]
struct FixtureThread {
    account: String,
    #[serde(default)]
    category: String,
    #[serde(default)]
    labels: Vec<String>,
    #[serde(default)]
    important: bool,
    #[serde(default)]
    spam: bool,
    #[serde(default)]
    trash: bool,
    messages: Vec<FixtureMessage>,
}

#[derive(Deserialize)]
struct FixtureMessage {
    from: Person,
    ago: i64,
    text: String,
    #[serde(default)]
    to: Vec<Person>,
    #[serde(default)]
    cc: Vec<Person>,
    #[serde(default)]
    subject: Option<String>,
    #[serde(default)]
    html: String,
    #[serde(default)]
    unread: bool,
    #[serde(default)]
    starred: bool,
    #[serde(default)]
    attachments: Vec<FixtureFile>,
    #[serde(default)]
    unsubscribe: String,
}

#[derive(Deserialize)]
struct FixtureFile {
    name: String,
    mime: String,
    size: usize,
    #[serde(default)]
    inline: bool,
    #[serde(default)]
    cid: String,
    #[serde(default)]
    data: String,
}

/// Fake Gmail ids: thread `n` is `THREAD_BASE + 100 n`, its messages follow.
const THREAD_BASE: u64 = 1_790_000_000_000_000_000;

pub fn load(path: &str, now: i64) -> Result<State> {
    let text = std::fs::read_to_string(path).with_context(|| format!("reading {path}"))?;
    let root: Root = serde_json::from_str(&text).context("fixture")?;
    let mut accounts = root.accounts;
    for account in &mut accounts {
        if account.state.is_empty() {
            account.state = "ok".into();
        }
        account.synced_at = now;
    }
    let mut mails = Vec::new();
    for (n, thread) in root.threads.iter().enumerate() {
        let me =
            accounts.iter().find(|a| a.id == thread.account).map(|a| a.email.clone()).unwrap_or_default();
        let id = THREAD_BASE + 100 * (n as u64 + 1);
        let subject = thread.messages.first().and_then(|m| m.subject.clone()).unwrap_or_default();
        for (k, message) in thread.messages.iter().enumerate() {
            let mine = message.from.email.eq_ignore_ascii_case(&me);
            let reply = if k == 0 { subject.clone() } else { format!("Re: {subject}") };
            mails.push(mail(thread, message, mine, (id, id + k as u64 + 1), now, reply));
        }
    }
    mails.sort_by_key(|m| m.date);
    for (uid, mail) in mails.iter_mut().enumerate() {
        mail.uid = uid as u32 + 1;
    }
    let next_uid = mails.len() as u32;
    Ok(State { accounts, labels: root.labels, mails, next_uid, ..State::default() })
}

fn mail(
    t: &FixtureThread,
    m: &FixtureMessage,
    mine: bool,
    ids: (u64, u64),
    now: i64,
    subject: String,
) -> Mail {
    let mut labels = t.labels.clone();
    if mine && let Some(inbox) = labels.iter().position(|l| l == "inbox") {
        labels[inbox] = "sent".into();
    }
    let files = m
        .attachments
        .iter()
        .map(|f| File {
            name: f.name.clone(),
            mime: f.mime.clone(),
            size: f.size,
            inline: f.inline,
            cid: f.cid.clone(),
            data: f.data.clone(),
        })
        .collect();
    Mail {
        uid: 0,
        id: ids.1.to_string(),
        thread: ids.0.to_string(),
        account: t.account.clone(),
        from: m.from.clone(),
        to: m.to.clone(),
        cc: m.cc.clone(),
        date: now - m.ago * 60_000,
        subject,
        text: m.text.clone(),
        html: m.html.clone(),
        unread: m.unread,
        starred: m.starred,
        important: t.important,
        labels,
        trash: t.trash,
        spam: t.spam,
        category: t.category.clone(),
        files,
        unsubscribe: m.unsubscribe.clone(),
    }
}
