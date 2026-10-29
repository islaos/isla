//! Real mode's shared state: GOA's Google accounts and the state each one
//! is in, every account's mailboxes, the notification settings and the
//! contacts seen; and running work on an account's IMAP session, which
//! keeps the account's state current.

mod cache;
mod requests;
mod watch;

use std::collections::HashMap;
use std::sync::{LazyLock, Mutex, MutexGuard, PoisonError};

use anyhow::Result;
use serde_json::json;

use crate::goa;
use crate::imap::folders::{self, Folders};
use crate::imap::{Session, pool};
use crate::model::{Account, Person};
use crate::proto::{self, Failure};
use crate::rules::Notify;

pub use requests::handle;

#[derive(Default)]
pub struct Engine {
    pub accounts: Vec<Account>,
    pub loaded: bool,
    pub folders: HashMap<String, Folders>,
    pub notify: Notify,
    pub contacts: HashMap<String, Vec<Person>>,
}

static ENGINE: LazyLock<Mutex<Engine>> = LazyLock::new(Mutex::default);

pub fn engine() -> MutexGuard<'static, Engine> {
    ENGINE.lock().unwrap_or_else(PoisonError::into_inner)
}

pub fn start() {
    goa::watch::start(|| {
        if let Err(failure) = read_goa() {
            eprintln!("isla-mail: {failure}");
        }
    });
    std::thread::spawn(|| {
        if let Err(failure) = read_goa() {
            eprintln!("isla-mail: {failure}");
        }
    });
}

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

/// Runs `work` on a session of the account, with its mailboxes, and
/// records the account's state from how it went.
pub fn session<T>(id: &str, mut work: impl FnMut(&mut Session, &Folders) -> Result<T>) -> Result<T> {
    let account = account(id)?;
    let result = pool::with(id, &account.email, |s| {
        let known = engine().folders.get(id).cloned();
        let folders = match known {
            Some(folders) => folders,
            None => {
                let found = folders::discover(s)?;
                engine().folders.insert(id.to_owned(), found.clone());
                found
            }
        };
        work(s, &folders)
    });
    match result.as_ref().map_err(|e| e.downcast_ref::<Failure>()) {
        Ok(_) => set_state(id, "ok", ""),
        Err(Some(f)) if matches!(f.code, "reauth" | "offline") => {
            pool::forget(id);
            set_state(id, f.code, &f.message);
        }
        Err(_) => {}
    }
    result
}

/// Every box id of an account known so far.
pub fn box_ids(id: &str) -> Vec<String> {
    let engine = engine();
    let Some(folders) = engine.folders.get(id) else { return vec!["inbox".into()] };
    let roles = crate::model::ROLES.iter().filter(|r| folders.roles.contains_key(**r)).map(|r| r.to_string());
    roles.chain(folders.labels.iter().map(|(name, _)| format!("label:{name}"))).collect()
}
