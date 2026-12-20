//! Real mode's shared state: GOA's accounts, the ones Isla syncs, their
//! caches and states, the window and the network state; and its start
//! (Google client, GOA watch, sync worker).

pub mod account;
pub mod cache;
mod goa_watch;
mod reads;
pub mod requests;
pub mod series;
pub mod status;
pub mod worker;

use std::collections::HashMap;
use std::sync::{Arc, LazyLock, Mutex, MutexGuard, PoisonError};

use chrono::{Duration, Local};

use crate::feed::Feed;
use crate::goa;
use crate::google::Api;
use crate::google::http::Ureq;
use crate::google::tokens::Tokens;
use crate::model::Account;
use cache::AccountCache;

pub use requests::handle;

#[derive(Default)]
pub struct Engine {
    /// GOA's Google accounts, as last read.
    pub goa: Vec<Account>,
    /// The accounts Isla syncs (`setAccounts`).
    pub on: Vec<String>,
    /// The state a sync left per account: `(state, reason)`.
    pub states: HashMap<String, (String, String)>,
    pub caches: HashMap<String, AccountCache>,
    /// The synced window, Unix ms.
    pub from: i64,
    pub to: i64,
    /// `Some(ms of the last good sync)` while the network is down.
    pub offline_since: Option<i64>,
    /// Accounts read from their secret iCal address instead of the API.
    pub feeds: HashMap<String, Feed>,
}

impl Engine {
    pub fn email(&self, account: &str) -> Option<String> {
        self.goa.iter().find(|a| a.id == account).map(|a| a.email.clone())
    }
}

static ENGINE: LazyLock<Mutex<Engine>> = LazyLock::new(Mutex::default);
static API: LazyLock<Api> =
    LazyLock::new(|| Api::new(Arc::new(Ureq::new()), Tokens::new(Box::new(goa::GoaTokens))));

pub fn engine() -> MutexGuard<'static, Engine> {
    ENGINE.lock().unwrap_or_else(PoisonError::into_inner)
}

pub fn api() -> &'static Api {
    &API
}

pub fn now_ms() -> i64 {
    chrono::Utc::now().timestamp_millis()
}

/// 7 days back to 60 days ahead, whole local days (it moves once a day,
/// so the sync tokens of a window last the day).
pub fn default_window() -> (i64, i64) {
    let today = Local::now().date_naive().and_hms_opt(0, 0, 0).unwrap_or_default();
    let ms = |days: i64| {
        (today + Duration::days(days))
            .and_local_timezone(Local)
            .earliest()
            .map_or(0, |t| t.timestamp_millis())
    };
    (ms(-7), ms(61))
}

/// Extends the window to cover today's default one.
pub fn roll_window() {
    let (from, to) = default_window();
    let mut engine = engine();
    if engine.from == 0 || engine.from > from {
        engine.from = from;
    }
    engine.to = engine.to.max(to);
}

pub fn start() {
    roll_window();
    worker::start();
    goa::watch::start(status::goa_changed);
    // GOA's accounts (and their ICS addresses) before the first request.
    std::thread::spawn(|| {
        if let Err(failure) = status::read_goa() {
            eprintln!("isla-calendar: {failure}");
        }
    });
}
