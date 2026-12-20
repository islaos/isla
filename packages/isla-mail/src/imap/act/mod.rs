//! `act` over IMAP, on every message of the threads wherever it is (All
//! Mail, Trash, Spam): Gmail labels (X-GM-LABELS: `\Inbox`, `\Important`,
//! user labels) and flags (`\Seen`, `\Flagged`); trash and spam MOVE to
//! the special-use mailbox, and their undo back to All Mail, with
//! `\Inbox` again only on the messages that had it.

use anyhow::Result;

use super::cmd::{search, uid_set};
use super::folders::Folders;
use super::list::any_thread;
use super::{Session, failure};
use crate::proto::{Failure, fail};
use change::{Change, change};
use moves::{into, out};

mod change;
mod moves;

/// Where messages can be: All Mail holds all but Trash and Spam.
pub(super) const PLACES: &[&str] = &["all", "trash", "spam"];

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

/// The threads' messages in a role's mailbox (selected read-write) as a
/// UID set; None when it has none or Gmail has no such mailbox.
pub(super) fn messages(
    s: &mut Session,
    folders: &Folders,
    role: &str,
    threads: &[String],
) -> Result<Option<String>> {
    let Ok(mailbox) = folders.mailbox(role) else { return Ok(None) };
    s.select(mailbox).map_err(failure)?;
    let uids = search(s, &any_thread(threads), "")?;
    Ok((!uids.is_empty()).then(|| uid_set(&uids)))
}

#[cfg(test)]
mod tests;
