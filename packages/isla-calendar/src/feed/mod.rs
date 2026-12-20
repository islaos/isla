//! The view-only fallback (calendar-final SPEC 8.5): an account read from
//! its secret iCal address (`ics`, `icsClear`), kept in the keyring,
//! fetched every 15 min with `ETag`.

mod fetch;
mod keyring;

use std::collections::HashSet;
use std::sync::{LazyLock, Mutex, PoisonError};
use std::time::{Duration, Instant};

use anyhow::Result;
use serde_json::{Value, json};

use crate::ics;
use crate::model::Account;
use crate::proto::{Failure, Handled, Req};
use crate::sync::cache::{self, AccountCache};
use crate::sync::{engine, status, worker};
use fetch::{fetch, store};

const PERIOD: Duration = Duration::from_secs(15 * 60);

/// One account's address and its last fetch.
#[derive(Clone, Debug, Default)]
pub struct Feed {
    pub url: String,
    pub etag: String,
    pub fetched: Option<Instant>,
}

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "ics" => req.spawn(set),
        "icsClear" => req.spawn(clear),
        _ => return Err(req),
    }
    Ok(())
}

/// Looks up the stored address of the accounts not seen before, in the
/// background (a locked keyring may take seconds); found ones switch to
/// their feed, are reported and synced.
pub fn discover(accounts: &[Account]) {
    static SEEN: LazyLock<Mutex<HashSet<String>>> = LazyLock::new(Mutex::default);
    let fresh: Vec<(String, String)> = {
        let mut seen = SEEN.lock().unwrap_or_else(PoisonError::into_inner);
        accounts
            .iter()
            .filter(|a| seen.insert(a.id.clone()))
            .map(|a| (a.id.clone(), a.email.clone()))
            .collect()
    };
    if fresh.is_empty() {
        return;
    }
    std::thread::spawn(move || {
        let mut found = Vec::new();
        for (id, email) in fresh {
            if let Some(url) = keyring::lookup(&email) {
                engine().feeds.insert(id.clone(), Feed { url, ..Feed::default() });
                found.push(id);
            }
        }
        if !found.is_empty() {
            status::emit_accounts();
            worker::queue(found, true);
        }
    });
}

fn email(account: &str) -> Result<String, Failure> {
    engine().email(account).ok_or_else(|| Failure::new("notFound", format!("no GOA account `{account}`")))
}

fn set(req: &Req) -> Result<Value> {
    let account = req.str("account")?;
    let url = req.str("url")?.trim().to_owned();
    if !ics::valid_url(&url) {
        return Err(Failure::new("invalid", "not a secret iCal address (.../private-.../basic.ics)").into());
    }
    let email = email(&account)?;
    let mut feed = Feed { url: url.clone(), ..Feed::default() };
    let fetched = fetch(&account, &mut feed)?.ok_or_else(|| Failure::new("http", "empty answer"))?;
    keyring::store(&email, &url)?;
    let count = fetched.events.len();
    engine().feeds.insert(account.clone(), feed);
    store(&account, fetched, true);
    status::emit_accounts();
    Ok(json!({ "count": count }))
}

fn clear(req: &Req) -> Result<Value> {
    let account = req.str("account")?;
    keyring::clear(&email(&account)?);
    {
        let mut engine = engine();
        engine.feeds.remove(&account);
        // The API's events are new to the cache: no invite storm.
        engine.caches.insert(account.clone(), AccountCache::default());
    }
    cache::remove(&account);
    status::emit_accounts();
    worker::queue(vec![account], true);
    Ok(json!({}))
}

/// A periodic (or forced) refetch of an ICS account.
pub fn sync(account: &str, force: bool) {
    let Some(mut feed) = engine().feeds.get(account).cloned() else { return };
    if !force && feed.fetched.is_some_and(|at| at.elapsed() < PERIOD) {
        return;
    }
    let result = fetch(account, &mut feed);
    if let Some(slot) = engine().feeds.get_mut(account) {
        *slot = feed;
    }
    match result {
        Ok(Some(fetched)) => store(account, fetched, false),
        Ok(None) => status::online(),
        Err(failure) => status::failed(account, &failure),
    }
}
