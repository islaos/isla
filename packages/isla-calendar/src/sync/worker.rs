//! The sync worker: one thread that syncs accounts one at a time, when
//! asked (`setAccounts`, `refresh`, after a write) and every poll period.

use std::sync::LazyLock;
use std::sync::mpsc::{Receiver, RecvTimeoutError, Sender, channel};
use std::sync::{Mutex, PoisonError};
use std::time::{Duration, Instant};

use super::{account, engine, roll_window, status};
use crate::feed;

enum Job {
    /// Sync these accounts; `force` skips the ICS feeds' 15 min wait.
    Sync(Vec<String>, bool),
    Period(u64),
}

static QUEUE: LazyLock<Mutex<Option<Sender<Job>>>> = LazyLock::new(Mutex::default);

fn send(job: Job) {
    if let Some(tx) = &*QUEUE.lock().unwrap_or_else(PoisonError::into_inner) {
        let _ = tx.send(job);
    }
}

pub fn queue(accounts: Vec<String>, force: bool) {
    send(Job::Sync(accounts, force));
}

/// The poll period, in seconds (`poll`).
pub fn period(seconds: u64) {
    send(Job::Period(seconds.max(30)));
}

/// Every account that is on.
pub fn all() -> Vec<String> {
    engine().on.clone()
}

pub fn start() {
    let (tx, rx) = channel();
    *QUEUE.lock().unwrap_or_else(PoisonError::into_inner) = Some(tx);
    std::thread::spawn(move || run(&rx));
}

fn run(rx: &Receiver<Job>) {
    let mut period = Duration::from_secs(300);
    let mut due = Instant::now() + period;
    loop {
        let job = rx.recv_timeout(due.saturating_duration_since(Instant::now()));
        let (mut accounts, mut force) = match job {
            Ok(Job::Sync(accounts, force)) => (accounts, force),
            Ok(Job::Period(seconds)) => {
                period = Duration::from_secs(seconds);
                due = Instant::now() + period;
                continue;
            }
            Err(RecvTimeoutError::Timeout) => {
                due = Instant::now() + period;
                roll_window();
                (all(), false)
            }
            Err(RecvTimeoutError::Disconnected) => return,
        };
        // Jobs that piled up meanwhile join this round.
        while let Ok(job) = rx.try_recv() {
            match job {
                Job::Sync(more, more_force) => {
                    accounts.extend(more);
                    force |= more_force;
                }
                Job::Period(seconds) => period = Duration::from_secs(seconds),
            }
        }
        accounts.sort();
        accounts.dedup();
        for id in accounts {
            sync(&id, force);
        }
    }
}

/// One account, if it is on and GOA still has it: from its ICS address
/// when it has one, else from the API.
fn sync(id: &str, force: bool) {
    // `setAccounts` can come before the first read of GOA ends.
    let unread = engine().goa.is_empty();
    if unread && let Err(failure) = status::read_goa() {
        eprintln!("isla-calendar: {failure}");
    }
    let (on, known, ics) = {
        let engine = engine();
        (
            engine.on.iter().any(|a| a == id),
            engine.goa.iter().any(|a| a.id == id),
            engine.feeds.contains_key(id),
        )
    };
    if !on || !known {
        return;
    }
    if ics { feed::sync(id, force) } else { account::sync(id) }
}
