//! Account states and the network state: what `accounts` and
//! `accountsChanged` report, a failed sync's effect, `offline` / `online`.

use serde_json::{Value, json};

use super::{Engine, api, engine, worker};
use crate::model::Account;
use crate::proto::{self, Failure};
use crate::{feed, goa};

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

/// Re-reads GOA's accounts (and the ICS addresses of new ones); gives
/// back the previous list. An account signed in again (AttentionNeeded
/// cleared) loses its old verdict.
pub fn read_goa() -> Result<Vec<Account>, Failure> {
    let list = goa::accounts()?;
    {
        let mut engine = engine();
        let was_flagged = |id: &str| engine.goa.iter().any(|a| a.id == id && a.attention);
        let fixed: Vec<String> =
            list.iter().filter(|a| !a.attention && was_flagged(&a.id)).map(|a| a.id.clone()).collect();
        for id in fixed {
            engine.states.remove(&id);
        }
    }
    feed::discover(&list);
    probe(&list);
    Ok(std::mem::replace(&mut engine().goa, list))
}

/// Asks GOA for a token of the accounts no sync has judged yet: one it
/// cannot give means a new sign in, even before GOA sets AttentionNeeded
/// (it only does after a try).
fn probe(accounts: &[Account]) {
    for account in accounts {
        let unknown = {
            let engine = engine();
            !engine.states.contains_key(&account.id) && !engine.feeds.contains_key(&account.id)
        };
        if !unknown || !account.calendar_enabled {
            continue;
        }
        if let Err(failure) = api().token(&account.id)
            && failure.code == "reauth"
        {
            engine().states.insert(account.id.clone(), ("reauth".into(), failure.message));
        }
    }
}

/// GOA signalled a change: report it, and sync again the accounts that
/// are on and new to GOA, had Calendar switched, or got signed in again
/// (AttentionNeeded cleared).
pub fn goa_changed() {
    let old = match read_goa() {
        Ok(old) => old,
        Err(failure) => {
            eprintln!("isla-calendar: {failure}");
            Vec::new()
        }
    };
    emit_accounts();
    let retry: Vec<String> = {
        let engine = engine();
        // Unchanged: same Calendar switch, and not a cleared AttentionNeeded.
        let moved = |now: &Account| {
            !old.iter().any(|a| {
                a.id == now.id
                    && a.calendar_enabled == now.calendar_enabled
                    && (now.attention || !a.attention)
            })
        };
        engine.goa.iter().filter(|a| engine.on.contains(&a.id) && moved(a)).map(|a| a.id.clone()).collect()
    };
    if !retry.is_empty() {
        worker::queue(retry, true);
    }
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
