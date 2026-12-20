//! What a fixture message looks like to the reads: its box membership,
//! list row and the parsed message `thread` returns.

use std::collections::HashMap;

use base64::Engine;

use super::{File, Mail};
use crate::mime::{Parsed, html};
use crate::model::{Attachment, Message, Row, snippet};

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
