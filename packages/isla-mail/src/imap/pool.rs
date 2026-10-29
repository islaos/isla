//! Signed-in sessions per account: at most `OPEN` connections at once
//! (requests, snippet workers and the watcher alike; a request waits for
//! a free one), idle ones kept between requests so a request rarely pays
//! for TLS and XOAUTH2; a kept session that went stale is replaced once.

use std::collections::HashMap;
use std::sync::{Condvar, LazyLock, Mutex, MutexGuard, PoisonError};
use std::time::Duration;

use anyhow::Result;

use super::{Session, open};
use crate::proto::Failure;

/// Connections open at once per account, Gmail allowing 15.
const OPEN: usize = 8;

/// One of the account's `OPEN` slots, given back when dropped.
pub struct Permit(String);

impl Drop for Permit {
    fn drop(&mut self) {
        if let Some(n) = counts().get_mut(&self.0) {
            *n = n.saturating_sub(1);
        }
        FREED.notify_all();
    }
}

/// A session and the slot it takes.
pub struct Held {
    pub session: Session,
    _permit: Permit,
}

static COUNTS: LazyLock<Mutex<HashMap<String, usize>>> = LazyLock::new(Mutex::default);
static FREED: Condvar = Condvar::new();
static IDLE: LazyLock<Mutex<HashMap<String, Vec<Held>>>> = LazyLock::new(Mutex::default);

fn counts() -> MutexGuard<'static, HashMap<String, usize>> {
    COUNTS.lock().unwrap_or_else(PoisonError::into_inner)
}

fn take_idle(account: &str) -> Option<Held> {
    IDLE.lock().unwrap_or_else(PoisonError::into_inner).get_mut(account)?.pop()
}

/// A free slot now, if any.
fn try_permit(account: &str) -> Option<Permit> {
    let mut counts = counts();
    let n = counts.entry(account.to_owned()).or_default();
    if *n >= OPEN {
        return None;
    }
    *n += 1;
    Some(Permit(account.to_owned()))
}

/// A kept session, else a slot for a new one, waiting while all are taken.
fn acquire(account: &str) -> std::result::Result<Held, Permit> {
    loop {
        if let Some(held) = take_idle(account) {
            return Ok(held);
        }
        if let Some(permit) = try_permit(account) {
            return Err(permit);
        }
        let guard = counts();
        // Woken by a freed slot or a session given back.
        drop(FREED.wait_timeout(guard, Duration::from_secs(1)).unwrap_or_else(PoisonError::into_inner));
    }
}

/// A slot for a connection kept outside the pool (the watcher's).
pub fn permit(account: &str) -> Permit {
    match acquire(account) {
        // A kept session gives its slot up for it.
        Ok(held) => {
            let Held { session, _permit } = held;
            drop(session);
            _permit
        }
        Err(permit) => permit,
    }
}

fn give(account: &str, held: Held) {
    IDLE.lock().unwrap_or_else(PoisonError::into_inner).entry(account.to_owned()).or_default().push(held);
    FREED.notify_all();
}

/// Drops an account's kept sessions (signed out, removed, token renewed).
pub fn forget(account: &str) {
    let kept = IDLE.lock().unwrap_or_else(PoisonError::into_inner).remove(account);
    drop(kept);
}

fn offline(error: &anyhow::Error) -> bool {
    error.downcast_ref::<Failure>().is_some_and(|f| f.code == "offline")
}

/// Runs `work` on a session of `account`: a kept one, or a new one when
/// none is kept or the kept one turns out to be dead. The session is
/// kept again only when `work` succeeded.
pub fn with<T>(account: &str, email: &str, mut work: impl FnMut(&mut Session) -> Result<T>) -> Result<T> {
    let permit = match acquire(account) {
        Ok(mut held) => match work(&mut held.session) {
            Ok(value) => {
                give(account, held);
                return Ok(value);
            }
            Err(error) if !offline(&error) => return Err(error),
            // Stale: Gmail closes idle sessions; try once on a new one.
            Err(_) => held._permit,
        },
        Err(permit) => permit,
    };
    let mut held = Held { session: open(account, email)?, _permit: permit };
    let value = work(&mut held.session)?;
    give(account, held);
    Ok(value)
}

/// Up to `n` more sessions for helpers of a request, without waiting: the
/// kept ones, then new ones (signed in side by side) while slots are free.
pub fn extra(account: &str, email: &str, n: usize) -> Vec<Held> {
    let mut out = Vec::new();
    let mut permits = Vec::new();
    while out.len() + permits.len() < n {
        if let Some(held) = take_idle(account) {
            out.push(held);
        } else if let Some(permit) = try_permit(account) {
            permits.push(permit);
        } else {
            break;
        }
    }
    std::thread::scope(|scope| {
        let opening: Vec<_> = permits
            .into_iter()
            .map(|permit| {
                scope.spawn(move || open(account, email).map(|session| Held { session, _permit: permit }))
            })
            .collect();
        out.extend(opening.into_iter().filter_map(|job| job.join().ok()?.ok()));
    });
    out
}

/// Gives back sessions from `extra` that served well.
pub fn give_back(account: &str, held: Vec<Held>) {
    for h in held {
        give(account, h);
    }
}
