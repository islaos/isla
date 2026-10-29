//! `send`'s message: a text/plain reply quoting its source under "On
//! {date}, {name} wrote:", or a forward carrying the source's
//! attachments, threaded with In-Reply-To and References.

use anyhow::{Result, anyhow};
use chrono::TimeZone;
use lettre::message::header::ContentType;
use lettre::message::{Attachment, Mailbox, MultiPart, SinglePart};
use serde_json::Value;

use super::Parsed;
use crate::model::Person;
use crate::proto::Failure;

/// What the island asks to send.
pub struct Draft {
    /// reply | replyAll | forward
    pub mode: String,
    pub to: Vec<Person>,
    pub cc: Vec<Person>,
    pub bcc: Vec<Person>,
    pub subject: String,
    pub text: String,
}

impl Draft {
    pub fn forward(&self) -> bool {
        self.mode == "forward"
    }
}

/// `to`/`cc`/`bcc`: `[Person]` or strings (`Name <a@x>`, `a@x`).
pub fn people(value: Option<&Value>) -> Result<Vec<Person>> {
    let items = value.and_then(Value::as_array).cloned().unwrap_or_default();
    items
        .iter()
        .map(|item| match item {
            Value::String(text) => text
                .parse::<Mailbox>()
                .map(|m| Person { name: m.name.unwrap_or_default(), email: m.email.to_string() })
                .map_err(|e| Failure::new("invalid", format!("address `{text}`: {e}")).into()),
            Value::Object(_) => serde_json::from_value::<Person>(item.clone())
                .map_err(|e| Failure::new("invalid", format!("person: {e}")).into()),
            _ => Err(Failure::new("invalid", "a recipient is neither a string nor a person").into()),
        })
        .collect()
}

/// The source's date as the quote header shows it, local time.
fn when(ms: i64) -> String {
    chrono::Local
        .timestamp_millis_opt(ms)
        .single()
        .map_or_else(String::new, |t| t.format("%a, %b %-d, %Y at %H:%M").to_string())
}

/// The text sent: the draft, then the quoted or forwarded source.
pub fn body(draft: &Draft, source: &Parsed) -> String {
    let original = &source.message;
    let mut out = draft.text.trim_end().to_owned();
    out.push_str("\n\n");
    if draft.forward() {
        let to: Vec<String> = original.to.iter().map(Person::display).collect();
        out.push_str("---------- Forwarded message ---------\n");
        out.push_str(&format!("From: {}\n", original.from.display()));
        out.push_str(&format!("Date: {}\n", when(original.date)));
        out.push_str(&format!("Subject: {}\n", original.subject));
        out.push_str(&format!("To: {}\n\n", to.join(", ")));
        out.push_str(&original.text);
    } else {
        out.push_str(&format!("On {}, {} wrote:\n", when(original.date), original.from.display()));
        for line in original.text.lines() {
            out.push_str(if line.is_empty() || line.starts_with('>') { ">" } else { "> " });
            out.push_str(line);
            out.push('\n');
        }
    }
    out
}

/// The subject: the draft's, else `Re:`/`Fwd:` and the source's.
pub fn subject(draft: &Draft, source: &Parsed) -> String {
    if !draft.subject.trim().is_empty() {
        return draft.subject.clone();
    }
    let prefix = if draft.forward() { "Fwd: " } else { "Re: " };
    format!("{prefix}{}", source.message.subject)
}

fn mailbox(person: &Person) -> Result<Mailbox> {
    let address =
        person.email.parse().map_err(|e| Failure::new("invalid", format!("{}: {e}", person.email)))?;
    Ok(Mailbox::new(Some(person.name.clone()).filter(|n| !n.is_empty() && n != "me"), address))
}

/// The whole message, from `me`.
pub fn build(draft: &Draft, me: &Person, source: &Parsed) -> Result<lettre::Message> {
    if draft.to.is_empty() && draft.cc.is_empty() && draft.bcc.is_empty() {
        return Err(Failure::new("invalid", "no recipient").into());
    }
    let mut builder = lettre::Message::builder().from(mailbox(me)?).subject(subject(draft, source));
    for person in &draft.to {
        builder = builder.to(mailbox(person)?);
    }
    for person in &draft.cc {
        builder = builder.cc(mailbox(person)?);
    }
    for person in &draft.bcc {
        builder = builder.bcc(mailbox(person)?);
    }
    if !source.message_id.is_empty() {
        let mut references = source.references.clone();
        references.push(source.message_id.clone());
        builder = builder.in_reply_to(source.message_id.clone()).references(references.join(" "));
    }
    let text = SinglePart::plain(body(draft, source));
    let forwarded: Vec<SinglePart> = if draft.forward() {
        source
            .message
            .attachments
            .iter()
            .zip(&source.files)
            .filter(|(a, _)| !a.inline)
            .map(|(a, bytes)| {
                let kind = ContentType::parse(&a.mime).unwrap_or(ContentType::TEXT_PLAIN);
                Attachment::new(a.name.clone()).body(bytes.clone(), kind)
            })
            .collect()
    } else {
        Vec::new()
    };
    let message = if forwarded.is_empty() {
        builder.singlepart(text)
    } else {
        let mixed = forwarded.into_iter().fold(MultiPart::mixed().singlepart(text), |m, p| m.singlepart(p));
        builder.multipart(mixed)
    };
    message.map_err(|e| anyhow!(Failure::new("invalid", e)))
}
