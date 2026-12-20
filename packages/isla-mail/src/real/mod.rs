//! Real mode's shared state: GOA's Google accounts and the state each one
//! is in, every account's mailboxes, the notification settings and the
//! contacts seen; and running work on an account's IMAP session, which
//! keeps the account's state current.

mod accounts;
mod cache;
mod requests;
mod watch;

use std::collections::HashMap;
use std::sync::{LazyLock, Mutex, MutexGuard, PoisonError};

use anyhow::Result;

use crate::goa;
use crate::imap::folders::{self, Folders};
use crate::imap::{Session, pool};
use crate::model::{Account, Person};
use crate::proto::Failure;
use crate::rules::Notify;

pub use accounts::{account, read_goa, set_state};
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
