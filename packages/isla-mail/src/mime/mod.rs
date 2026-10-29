//! Messages in and out: a raw RFC 5322 message parsed into the protocol's
//! `Message` (parse), its HTML sanitized (html), replies and forwards
//! built (compose).

pub mod compose;
mod css;
pub mod html;

#[cfg(test)]
mod tests;

use std::collections::HashMap;

use base64::Engine;
use mail_parser::{Address, MessageParser, MimeHeaders};

use crate::model::{Attachment, Message, Person, snippet};

/// A parsed message: what the island sees, plus what replies and
/// attachments need.
pub struct Parsed {
    pub message: Message,
    /// Each attachment's bytes, by `Attachment::index`.
    pub files: Vec<Vec<u8>>,
    /// Message-ID with its `<>`, "" if none.
    pub message_id: String,
    pub references: Vec<String>,
}

/// `raw` parsed; `images` keeps remote images in the HTML. Ids, flags
/// and the account are left for the caller.
pub fn parse(raw: &[u8], images: bool) -> Option<Parsed> {
    let mail = MessageParser::default().parse(raw)?;
    let (attachments, files, cids) = parts(&mail);
    let text = mail.body_text(0).map(|t| t.into_owned()).unwrap_or_default();
    let has_html = mail.html_part(0).is_some_and(|p| p.is_text_html());
    let (html, remote_images) = match mail.body_html(0) {
        Some(html) if has_html => html::sanitize(&html, images, &cids),
        _ => (String::new(), false),
    };
    let message = Message {
        from: people(mail.from()).into_iter().next().unwrap_or_default(),
        to: people(mail.to()),
        cc: people(mail.cc()),
        reply_to: people(mail.reply_to()),
        date: mail.date().map_or(0, |d| d.to_timestamp() * 1000),
        subject: mail.subject().unwrap_or_default().to_owned(),
        snippet: snippet(&text),
        text,
        html,
        remote_images,
        attachments,
        unsubscribe: unsubscribe(mail.header_raw("List-Unsubscribe").unwrap_or_default()),
        ..Message::default()
    };
    let message_id = mail.message_id().map(|id| format!("<{id}>")).unwrap_or_default();
    let references = ids(mail.references());
    Some(Parsed { message, files, message_id, references })
}

/// The snippet of a message's first bytes (a partial fetch).
pub fn preview(raw: &[u8]) -> String {
    MessageParser::default()
        .parse(raw)
        .and_then(|m| m.body_preview(400).map(|p| snippet(&p)))
        .unwrap_or_default()
}

/// The headers' people, for list rows: From and Subject.
pub fn headers(raw: &[u8]) -> (Person, String) {
    match MessageParser::default().parse_headers(raw) {
        Some(mail) => (
            people(mail.from()).into_iter().next().unwrap_or_default(),
            mail.subject().unwrap_or_default().to_owned(),
        ),
        None => (Person::default(), String::new()),
    }
}

/// Every address of a header (To, Cc...), for contacts too.
pub fn addresses(raw: &[u8]) -> Vec<Person> {
    let Some(mail) = MessageParser::default().parse_headers(raw) else { return Vec::new() };
    [mail.from(), mail.to(), mail.cc()].into_iter().flat_map(people).collect()
}

pub fn people(address: Option<&Address>) -> Vec<Person> {
    let Some(address) = address else { return Vec::new() };
    address
        .iter()
        .filter_map(|a| {
            let email = a.address()?.trim().to_owned();
            Some(Person { name: a.name().unwrap_or_default().trim().to_owned(), email })
        })
        .collect()
}

/// Largest `cid:` image put in the page, and all of them together (as
/// base64 they grow by a third).
const INLINE_IMAGE: usize = 512 * 1024;
const INLINE_TOTAL: usize = 1200 * 1024;

type Parts = (Vec<Attachment>, Vec<Vec<u8>>, HashMap<String, String>);

/// The attachments, their bytes, and the `cid:` images as `data:` URIs.
fn parts(mail: &mail_parser::Message) -> Parts {
    let mut list = Vec::new();
    let mut files = Vec::new();
    let mut cids = HashMap::new();
    let mut inlined = 0;
    for (index, part) in mail.attachments().enumerate() {
        let mime = part.content_type().map_or("application/octet-stream".to_owned(), |t| match t.subtype() {
            Some(sub) => format!("{}/{}", t.ctype(), sub).to_ascii_lowercase(),
            None => t.ctype().to_ascii_lowercase(),
        });
        let disposition_inline = part.content_disposition().is_some_and(|d| d.is_inline());
        let cid = part.content_id().map(|c| c.trim_matches(['<', '>']).to_owned());
        let mut inline = disposition_inline || (part.content_disposition().is_none() && cid.is_some());
        let bytes = part.contents().to_vec();
        if let Some(cid) = cid.filter(|_| mime.starts_with("image/")) {
            // A page past Chromium's 2 MB data: limit would not show: big
            // images stay attachments the reader lists.
            if bytes.len() <= INLINE_IMAGE && inlined + bytes.len() <= INLINE_TOTAL {
                inlined += bytes.len();
                let data = base64::engine::general_purpose::STANDARD.encode(&bytes);
                cids.insert(cid, format!("data:{mime};base64,{data}"));
            } else {
                inline = false;
            }
        }
        let name = part.attachment_name().map_or_else(|| format!("attachment-{}", index + 1), str::to_owned);
        list.push(Attachment { index, name, mime, size: bytes.len(), inline });
        files.push(bytes);
    }
    (list, files, cids)
}

/// The first `https` address of List-Unsubscribe, "" if none.
fn unsubscribe(header: &str) -> String {
    header
        .split(['<', '>', ','])
        .map(str::trim)
        .find(|s| s.starts_with("https://"))
        .unwrap_or_default()
        .to_owned()
}

/// Message ids of a References header, each with its `<>`.
fn ids(value: &mail_parser::HeaderValue) -> Vec<String> {
    let list: Vec<String> = match value {
        mail_parser::HeaderValue::Text(id) => vec![id.to_string()],
        mail_parser::HeaderValue::TextList(ids) => ids.iter().map(|i| i.to_string()).collect(),
        _ => Vec::new(),
    };
    list.into_iter().map(|id| format!("<{}>", id.trim_matches(['<', '>']))).collect()
}
