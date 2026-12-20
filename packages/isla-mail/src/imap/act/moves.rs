//! Moving threads into Trash or Spam and back, and the memory of which
//! messages were in the Inbox.

use std::collections::HashSet;
use std::sync::{LazyLock, Mutex, PoisonError};

use anyhow::Result;

use super::{PLACES, messages};
use crate::imap::cmd::{fetch, search, uid_set};
use crate::imap::folders::Folders;
use crate::imap::{Session, failure};

/// X-GM-MSGIDs that had `\Inbox` when this helper trashed or spammed
/// them, so the undo puts only those back in the Inbox.
static INBOXED: LazyLock<Mutex<HashSet<u64>>> = LazyLock::new(Mutex::default);

fn inboxed() -> std::sync::MutexGuard<'static, HashSet<u64>> {
    INBOXED.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Moves the threads' messages into Trash or Spam, remembering which
/// were in the Inbox.
pub(super) fn into(s: &mut Session, folders: &Folders, threads: &[String], to: &str) -> Result<bool> {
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
pub(super) fn out(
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
