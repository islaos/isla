//! The Gmail change each `act` op makes, before any connection is made.

use anyhow::Result;

use crate::imap::cmd::quote;
use crate::proto::fail;

/// What an op does.
#[derive(Debug, PartialEq)]
pub(super) enum Change {
    /// A STORE wherever the messages are.
    Store(String),
    /// A MOVE into Trash or Spam from wherever else they are.
    Into(&'static str),
    /// A MOVE from Trash or Spam back to All Mail.
    Out(&'static str),
}

/// The change an op makes; `label` is the user label's wire name.
pub(super) fn change(op: &str, label: &str) -> Result<Change> {
    let store = |sign: char, item: &str, value: &str| Change::Store(format!("{sign}{item}.SILENT ({value})"));
    Ok(match op {
        "archive" => store('-', "X-GM-LABELS", "\\Inbox"),
        "unarchive" => store('+', "X-GM-LABELS", "\\Inbox"),
        "read" => store('+', "FLAGS", "\\Seen"),
        "unread" => store('-', "FLAGS", "\\Seen"),
        "star" => store('+', "FLAGS", "\\Flagged"),
        "unstar" => store('-', "FLAGS", "\\Flagged"),
        "important" => store('+', "X-GM-LABELS", "\\Important"),
        "notImportant" => store('-', "X-GM-LABELS", "\\Important"),
        "label" | "unlabel" if label.is_empty() => return fail("invalid", "`label` is missing"),
        "label" => store('+', "X-GM-LABELS", &quote(label)),
        "unlabel" => store('-', "X-GM-LABELS", &quote(label)),
        "trash" => Change::Into("trash"),
        "spam" => Change::Into("spam"),
        "untrash" => Change::Out("trash"),
        "notSpam" => Change::Out("spam"),
        _ => return fail("invalid", format!("unknown op `{op}`")),
    })
}
