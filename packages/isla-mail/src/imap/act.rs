//! `act` over IMAP, on every message of the threads wherever it is (All
//! Mail, Trash, Spam): Gmail labels (X-GM-LABELS: `\Inbox`, `\Important`,
//! user labels) and flags (`\Seen`, `\Flagged`); trash and spam MOVE to
//! the special-use mailbox, and their undo back to All Mail, with
//! `\Inbox` again only on the messages that had it.

use std::collections::HashSet;
use std::sync::{LazyLock, Mutex, PoisonError};

use anyhow::Result;

use super::cmd::{fetch, quote, search, uid_set};
use super::folders::Folders;
use super::list::any_thread;
use super::{Session, failure};
use crate::proto::{Failure, fail};

/// Where messages can be: All Mail holds all but Trash and Spam.
const PLACES: &[&str] = &["all", "trash", "spam"];

/// What an op does.
#[derive(Debug, PartialEq)]
enum Change {
    /// A STORE wherever the messages are.
    Store(String),
    /// A MOVE into Trash or Spam from wherever else they are.
    Into(&'static str),
    /// A MOVE from Trash or Spam back to All Mail.
    Out(&'static str),
}

/// The change an op makes; `label` is the user label's wire name.
fn change(op: &str, label: &str) -> Result<Change> {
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

/// X-GM-MSGIDs that had `\Inbox` when this helper trashed or spammed
/// them, so the undo puts only those back in the Inbox.
static INBOXED: LazyLock<Mutex<HashSet<u64>>> = LazyLock::new(Mutex::default);

fn inboxed() -> std::sync::MutexGuard<'static, HashSet<u64>> {
    INBOXED.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Checks an op before any connection is made.
pub fn check(op: &str, label: &str) -> Result<()> {
    change(op, label).map(|_| ())
}

/// `inbox` (untrash and notSpam only) says whether the messages go back
/// to the Inbox; without it, those this helper saw there go back.
pub fn act(
    s: &mut Session,
    folders: &Folders,
    threads: &[String],
    op: &str,
    label: &str,
    inbox: Option<bool>,
) -> Result<()> {
    if threads.iter().any(|t| t.parse::<u64>().is_err()) {
        return fail("invalid", "thread ids are decimal numbers");
    }
    let wire = if label.is_empty() { String::new() } else { folders.label_wire(label) };
    let done = match change(op, &wire)? {
        Change::Store(store) => {
            let mut done = false;
            for place in PLACES {
                if let Some(set) = messages(s, folders, place, threads)? {
                    s.run_command_and_check_ok(format!("UID STORE {set} {store}")).map_err(failure)?;
                    done = true;
                }
            }
            done
        }
        Change::Into(to) => into(s, folders, threads, to)?,
        Change::Out(from) => out(s, folders, threads, from, inbox)?,
    };
    if !done {
        return Err(Failure::new("notFound", "no message of these threads is there").into());
    }
    Ok(())
}

/// Moves the threads' messages into Trash or Spam, remembering which
/// were in the Inbox.
fn into(s: &mut Session, folders: &Folders, threads: &[String], to: &str) -> Result<bool> {
    let mut done = false;
    for place in PLACES.iter().filter(|p| **p != to) {
        let Some(set) = messages(s, folders, place, threads)? else { continue };
        if *place == "all" {
            let uids: Vec<u32> = search(s, &format!("UID {set}"), "")?;
            let found = fetch(s, &uids, "(UID X-GM-MSGID X-GM-LABELS)")?;
            let had = found.iter().filter(|f| f.labels.iter().any(|l| l.eq_ignore_ascii_case("\\Inbox")));
            let mut inboxed = inboxed();
            if inboxed.len() > 10_000 {
                inboxed.clear();
            }
            inboxed.extend(had.map(|f| f.id));
        }
        s.uid_mv(&set, folders.mailbox(to)?).map_err(failure)?;
        done = true;
    }
    Ok(done)
}

/// Moves the threads' messages from Trash or Spam back to All Mail, and
/// labels `\Inbox` the ones `inbox` (or the memory) says.
fn out(
    s: &mut Session,
    folders: &Folders,
    threads: &[String],
    from: &str,
    inbox: Option<bool>,
) -> Result<bool> {
    let Some(set) = messages(s, folders, from, threads)? else { return Ok(false) };
    s.uid_mv(&set, folders.mailbox("all")?).map_err(failure)?;
    let Some(set) = messages(s, folders, "all", threads)? else { return Ok(true) };
    let uids = search(s, &format!("UID {set}"), "")?;
    let found = fetch(s, &uids, "(UID X-GM-MSGID)")?;
    let back: Vec<u32> = {
        let mut inboxed = inboxed();
        found
            .iter()
            .filter(|f| (inboxed.remove(&f.id) && inbox != Some(false)) || inbox == Some(true))
            .map(|f| f.uid)
            .collect()
    };
    if !back.is_empty() {
        let command = format!("UID STORE {} +X-GM-LABELS.SILENT (\\Inbox)", uid_set(&back));
        s.run_command_and_check_ok(command).map_err(failure)?;
    }
    Ok(true)
}

/// The threads' messages in a role's mailbox (selected read-write) as a
/// UID set; None when it has none or Gmail has no such mailbox.
fn messages(s: &mut Session, folders: &Folders, role: &str, threads: &[String]) -> Result<Option<String>> {
    let Ok(mailbox) = folders.mailbox(role) else { return Ok(None) };
    s.select(mailbox).map_err(failure)?;
    let uids = search(s, &any_thread(threads), "")?;
    Ok((!uids.is_empty()).then(|| uid_set(&uids)))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ops_map_to_gmail_changes() {
        let store = |op: &str| change(op, "Fam&AO0-lia").unwrap();
        assert_eq!(store("archive"), Change::Store("-X-GM-LABELS.SILENT (\\Inbox)".into()));
        assert_eq!(store("read"), Change::Store("+FLAGS.SILENT (\\Seen)".into()));
        assert_eq!(store("label"), Change::Store("+X-GM-LABELS.SILENT (\"Fam&AO0-lia\")".into()));
        // Undoing trash goes back to All Mail, not straight to the Inbox.
        assert_eq!(store("untrash"), Change::Out("trash"));
        assert_eq!(store("spam"), Change::Into("spam"));
        assert!(change("label", "").is_err() && change("explode", "").is_err());
    }
}
