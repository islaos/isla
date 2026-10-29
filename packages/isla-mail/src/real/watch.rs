//! One watcher per account: its own connection IDLE on INBOX (re-issued
//! every 5 minutes), reconnecting with backoff while offline.
//! New messages go through the notification rules on the server
//! (`newMail`), then `unread` and `changed` follow.

use std::collections::{HashMap, HashSet, VecDeque};
use std::sync::{LazyLock, Mutex, PoisonError};
use std::time::{Duration, Instant};

use ::imap::extensions::idle::stop_on_any;
use anyhow::Result;
use serde_json::json;

use super::{engine, session, set_state};
use crate::imap::cmd::{Fetched, search, uid_set};
use crate::imap::{self, Session, boxes, failure, pool, thread};
use crate::model::Row;
use crate::proto::{self, Failure};
use crate::rules::{Rule, Watch};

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

/// Messages already announced, so one is never announced twice.
const REMEMBERED: usize = 500;
/// INTERNALDATE may lag the moment a message shows in the INBOX.
const SLACK_MS: i64 = 2 * 60_000;
/// Gmail's search may not see a message the moment it arrives: a rule
/// that matched nothing is asked again this many times, this far apart.
const RETRIES: u32 = 2;
const RETRY_WAIT: Duration = Duration::from_secs(5);

/// What a watcher knows between wakes: since when a message counts as
/// new (a message put back in the INBOX keeps its old date and gets a
/// new UID), and the X-GM-MSGIDs already announced.
struct Seen {
    since: i64,
    notified: VecDeque<u64>,
}

impl Seen {
    fn new() -> Seen {
        Seen { since: crate::now_ms() - SLACK_MS, notified: VecDeque::new() }
    }

    fn fresh(&self, f: &Fetched) -> bool {
        !f.has_flag("\\Seen") && (f.date == 0 || f.date >= self.since) && !self.notified.contains(&f.id)
    }

    fn remember(&mut self, id: u64) {
        if self.notified.len() == REMEMBERED {
            self.notified.pop_front();
        }
        self.notified.push_back(id);
    }
}

/// `newMail` for each new unread message the settings pass.
fn arrived(id: &str, s: &mut Session, uids: &[u32], seen: &mut Seen) -> Result<()> {
    let check = crate::now_ms();
    let notify = engine().notify.clone();
    if notify.watch() == Watch::Nothing {
        seen.since = check - SLACK_MS;
        return Ok(());
    }
    let mut pending: Vec<(Fetched, Row)> =
        thread::arrivals(s, uids)?.into_iter().filter(|(f, _)| seen.fresh(f)).collect();
    seen.since = check - SLACK_MS;
    // Every non-empty rule's search, so the first matching rule is named.
    let queries: Vec<String> = match notify.mode.as_str() {
        "rules" => notify.rules.iter().map(Rule::gmail).filter(|q| !q.is_empty()).collect(),
        _ => Vec::new(),
    };
    for attempt in 0..=RETRIES {
        if pending.is_empty() {
            break;
        }
        if attempt > 0 {
            std::thread::sleep(RETRY_WAIT);
        }
        let set = format!("UID {}", uid_set(&pending.iter().map(|(f, _)| f.uid).collect::<Vec<_>>()));
        let mut matched: HashMap<&str, Vec<u32>> = HashMap::new();
        for query in &queries {
            matched.insert(query, search(s, &set, query)?);
        }
        pending.retain(|(f, row)| {
            let pass = |q: &str| q.is_empty() || matched.get(q).is_some_and(|u| u.contains(&f.uid));
            let Some(rule) = notify.verdict(pass) else { return true };
            announce_new(id, row, rule);
            seen.remember(f.id);
            false
        });
    }
    Ok(())
}

fn announce_new(id: &str, row: &Row, rule: i64) {
    let message = json!({
        "id": row.id, "thread": row.thread, "from": row.from,
        "subject": row.subject, "snippet": row.snippet, "date": row.date,
    });
    proto::event("newMail", json!({ "account": id, "message": message, "rule": rule }));
}
