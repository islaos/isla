//! New-mail announcements: which fresh INBOX messages the notification
//! rules pass, each announced once.

use std::collections::{HashMap, VecDeque};
use std::time::Duration;

use anyhow::Result;
use serde_json::json;

use crate::imap::Session;
use crate::imap::cmd::{Fetched, search, uid_set};
use crate::imap::thread;
use crate::model::Row;
use crate::proto;
use crate::real::engine;
use crate::rules::{Rule, Watch};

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
pub(super) struct Seen {
    pub since: i64,
    notified: VecDeque<u64>,
}

impl Seen {
    pub fn new() -> Seen {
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
pub(super) fn arrived(id: &str, s: &mut Session, uids: &[u32], seen: &mut Seen) -> Result<()> {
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
