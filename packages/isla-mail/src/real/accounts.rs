//! GOA's accounts as real mode keeps them: read, merged with what the
//! connections learned, and the state each one is in.

use anyhow::Result;
use serde_json::json;

use super::{engine, watch};
use crate::goa;
use crate::model::Account;
use crate::proto::{self, Failure};

fn emit_accounts(accounts: &[Account]) {
    proto::event("accounts", json!({ "accounts": accounts }));
}

/// Reads GOA's accounts, keeps what the connections learned (offline,
/// a refused token) unless GOA says more, starts each usable account's
/// watcher, and says so when anything changed.
pub fn read_goa() -> Result<Vec<Account>, Failure> {
    let mut fresh = goa::accounts()?;
    let (changed, list) = {
        let mut engine = engine();
        for account in &mut fresh {
            let Some(old) = engine.accounts.iter().find(|a| a.id == account.id) else { continue };
            account.synced_at = old.synced_at;
            // GOA's own verdict wins; a sign in GOA still trusts keeps
            // the state its connection saw (offline, error).
            if account.state == "ok" && old.state != "reauth" && old.state != "mailOff" {
                (account.state, account.reason) = (old.state.clone(), old.reason.clone());
            }
        }
        let changed = engine.loaded && engine.accounts != fresh;
        engine.folders.retain(|id, _| fresh.iter().any(|a| &a.id == id));
        engine.accounts = fresh.clone();
        engine.loaded = true;
        (changed, fresh)
    };
    if changed {
        emit_accounts(&list);
    }
    for account in list.iter().filter(|a| a.mail_enabled) {
        watch::ensure(&account.id);
    }
    Ok(list)
}

/// The account's new state; tells the island when it changed.
pub fn set_state(id: &str, state: &str, reason: &str) {
    let list = {
        let mut engine = engine();
        let Some(account) = engine.accounts.iter_mut().find(|a| a.id == id) else { return };
        if state == "ok" {
            account.synced_at = crate::now_ms();
        }
        if account.state == state {
            return;
        }
        (account.state, account.reason) = (state.to_owned(), reason.to_owned());
        engine.accounts.clone()
    };
    emit_accounts(&list);
}

/// The account, if Mail may use it.
pub fn account(id: &str) -> Result<Account> {
    if !engine().loaded {
        read_goa()?;
    }
    let found = engine().accounts.iter().find(|a| a.id == id).cloned();
    let Some(account) = found else {
        return Err(Failure::new("notFound", format!("no account `{id}`")).into());
    };
    if !account.mail_enabled {
        return Err(Failure::new("mailOff", "Mail is off for this account in Online Accounts").into());
    }
    Ok(account)
}
