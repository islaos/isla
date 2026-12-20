//! One watcher per account: its own connection IDLE on INBOX (re-issued
//! every 5 minutes), reconnecting with backoff while offline.
//! New messages go through the notification rules on the server
//! (`newMail`), then `unread` and `changed` follow.

use std::collections::HashSet;
use std::sync::{LazyLock, Mutex, PoisonError};
use std::time::{Duration, Instant};

use ::imap::extensions::idle::stop_on_any;
use anyhow::Result;
use serde_json::json;

use super::{engine, session, set_state};
use arrive::{Seen, arrived};

mod arrive;
use crate::imap::cmd::search;
use crate::imap::{self, Session, boxes, failure, pool};
use crate::proto::{self, Failure};

/// IDLE is re-issued this often: a suspended laptop's connection is
/// found dead within it (Gmail itself would allow 29 minutes).
const IDLE: Duration = Duration::from_secs(5 * 60);
const FIRST_WAIT: Duration = Duration::from_secs(5);
const LONGEST_WAIT: Duration = Duration::from_secs(300);

static RUNNING: LazyLock<Mutex<HashSet<String>>> = LazyLock::new(Mutex::default);

/// Starts the account's watcher unless it runs.
pub fn ensure(id: &str) {
    if RUNNING.lock().unwrap_or_else(PoisonError::into_inner).insert(id.to_owned()) {
        let id = id.to_owned();
        std::thread::spawn(move || run(&id));
    }
}

fn run(id: &str) {
    let mut wait = FIRST_WAIT;
    // Ends when GOA no longer has the account or Mail is off for it.
    while let Ok(account) = super::account(id) {
        let began = Instant::now();
        let error = watch(id, &account.email).err().unwrap_or_else(|| anyhow::anyhow!("watch ended"));
        match error.downcast_ref::<Failure>() {
            Some(f) if matches!(f.code, "reauth" | "offline") => set_state(id, f.code, &f.message),
            _ => eprintln!("isla-mail: watching {id}: {error:#}"),
        }
        // A connection that lasted was not a failing one: start over.
        if began.elapsed() > LONGEST_WAIT {
            wait = FIRST_WAIT;
        }
        std::thread::sleep(wait);
        wait = (wait * 2).min(LONGEST_WAIT);
    }
    RUNNING.lock().unwrap_or_else(PoisonError::into_inner).remove(id);
    // Gone or Mail off: nothing it watched counts any more.
    proto::event("unread", json!({ "account": id, "watched": 0, "inbox": 0 }));
}

/// Watches until the connection fails.
fn watch(id: &str, email: &str) -> Result<()> {
    // The watcher's connection takes one of the account's slots.
    let _permit = pool::permit(id);
    let mut s = imap::open(id, email)?;
    let inbox = s.examine("INBOX").map_err(failure)?;
    let mut last = inbox.uid_next.unwrap_or(1).saturating_sub(1);
    set_state(id, "ok", "");
    announce(id, &mut s)?;
    let mut seen = Seen::new();
    loop {
        s.idle().timeout(IDLE).keepalive(true).wait_while(stop_on_any).map_err(failure)?;
        // `n:*` always holds the newest message, even below n.
        let fresh: Vec<u32> =
            search(&mut s, &format!("UID {}:*", last + 1), "")?.into_iter().filter(|u| *u > last).collect();
        if let Some(newest) = fresh.iter().max().copied() {
            arrived(id, &mut s, &fresh, &mut seen)?;
            last = newest;
        }
        announce(id, &mut s)?;
        proto::event("changed", json!({ "account": id, "boxes": ["inbox"] }));
    }
}

/// Sends `unread` from this session (it examines INBOX).
fn announce(id: &str, s: &mut Session) -> Result<()> {
    let notify = engine().notify.clone();
    let (watched, inbox) = boxes::unread(s, &notify)?;
    proto::event("unread", json!({ "account": id, "watched": watched, "inbox": inbox }));
    Ok(())
}

/// Sends `unread` from a pooled session.
pub fn report(id: &str) -> Result<()> {
    let notify = engine().notify.clone();
    let (watched, inbox) = session(id, |s, _| boxes::unread(s, &notify))?;
    proto::event("unread", json!({ "account": id, "watched": watched, "inbox": inbox }));
    Ok(())
}

pub fn report_later(id: &str) {
    let id = id.to_owned();
    std::thread::spawn(move || {
        if let Err(error) = report(&id) {
            eprintln!("isla-mail: unread count of {id}: {error:#}");
        }
    });
}
