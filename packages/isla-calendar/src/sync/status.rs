//! Account states and the network state: what `accounts` and
//! `accountsChanged` report, a failed sync's effect, `offline` / `online`.
//! The GOA re-read lives in `goa_watch` and is re-exported here.

use serde_json::{Value, json};

pub use super::goa_watch::{goa_changed, read_goa};
use super::{Engine, engine};
use crate::model::Account;
use crate::proto::{self, Failure};

/// The account as the island sees it: GOA's fields plus Isla's state.
/// A disabled Calendar or a stored ICS address wins, then a sync's
/// verdict (except a stale "ok" while GOA wants attention).
fn reported(engine: &Engine, goa: &Account) -> Account {
    let mut account = goa.clone();
    let cache = engine.caches.get(&account.id);
    account.synced_at = cache.map_or(0, |c| c.synced_at);
    account.ics = engine.feeds.contains_key(&account.id);
    let recorded = engine.states.get(&account.id).filter(|(state, _)| !(account.attention && state == "ok"));
    let (state, reason) = if !account.calendar_enabled {
        ("calendarOff".to_owned(), String::new())
    } else if account.ics {
        ("ics".to_owned(), String::new())
    } else if let Some((state, reason)) = recorded {
        (state.clone(), reason.clone())
    } else if account.attention {
        ("reauth".to_owned(), String::new())
    } else {
        ("ok".to_owned(), String::new())
    };
    account.state = state;
    account.reason = reason;
    account
}

pub fn accounts_json() -> Value {
    let engine = engine();
    let list: Vec<Account> = engine.goa.iter().map(|a| reported(&engine, a)).collect();
    json!(list)
}

pub fn emit_accounts() {
    let accounts = accounts_json();
    proto::event("accountsChanged", json!({ "accounts": accounts }));
}

/// Records a sync's verdict; reports the accounts when it changed.
pub fn set(account: &str, state: &str, reason: &str) {
    let changed = {
        let mut engine = engine();
        let entry = (state.to_owned(), reason.to_owned());
        engine.states.insert(account.to_owned(), entry.clone()) != Some(entry)
    };
    if changed {
        emit_accounts();
    }
}

/// A sync or write failed: the account's state, or the network's.
pub fn failed(account: &str, failure: &Failure) {
    eprintln!("isla-calendar: {account}: {failure}");
    match failure.code {
        "offline" => offline(),
        "reauth" | "blocked" | "apiDisabled" => set(account, failure.code, &failure.message),
        "notFound" | "conflict" | "invalid" | "readOnly" => {}
        _ => set(account, "error", &failure.message),
    }
}

pub fn offline() {
    let since = {
        let mut engine = engine();
        if engine.offline_since.is_some() {
            return;
        }
        let since = engine.caches.values().map(|c| c.synced_at).max().unwrap_or(0);
        engine.offline_since = Some(since);
        since
    };
    proto::event("offline", json!({ "since": since }));
}

pub fn online() {
    if engine().offline_since.take().is_some() {
        proto::event("online", Value::Null);
    }
}
