//! The fake helper's in-memory world: the fixture's accounts, calendars and
//! events, which accounts GOA "has" and Isla turned on, the synced window,
//! and undo tokens; the checks a write passes are in `checks`.

use std::collections::{HashMap, HashSet};

use serde_json::{Value, json};

use super::edit::Undo;
use super::fixture::{Fixture, at_minute};
use crate::model::{Account, Calendar, Event};

/// Events to send after a reply: (name, fields).
pub type Emits = Vec<(&'static str, Value)>;

#[derive(Default)]
pub struct State {
    pub accounts: Vec<Account>,
    pub goa: Vec<String>,
    pub on: Vec<String>,
    pub calendars: Vec<Calendar>,
    pub events: Vec<Event>,
    pub invite: Option<Event>,
    pub window: (i64, i64),
    pub delay_ms: u64,
    pub offline: bool,
    /// Accounts whose calendars went out once (`calendars` event).
    pub announced: HashSet<String>,
    pub undo: HashMap<String, Undo>,
    pub serial: u64,
    /// The fixture's `syncedAt` per account: the disk cache, read (and
    /// reported) only when `setAccounts` turns the account on, as the real
    /// helper does.
    pub disk: HashMap<String, i64>,
}

impl State {
    pub fn new(fixture: Fixture) -> State {
        let window = (at_minute(fixture.base, -7 * 1440), at_minute(fixture.base, 60 * 1440));
        let mut accounts = fixture.accounts;
        let disk = accounts.iter_mut().map(|a| (a.id.clone(), std::mem::take(&mut a.synced_at))).collect();
        State {
            goa: accounts.iter().map(|a| a.id.clone()).collect(),
            accounts,
            calendars: fixture.calendars,
            events: fixture.events,
            invite: fixture.invite,
            offline: fixture.offline,
            window,
            disk,
            ..State::default()
        }
    }

    /// The accounts GOA reports.
    pub fn goa_accounts(&self) -> Vec<&Account> {
        self.accounts.iter().filter(|a| self.goa.contains(&a.id)).collect()
    }

    pub fn account(&self, id: &str) -> Option<&Account> {
        self.goa_accounts().into_iter().find(|a| a.id == id)
    }

    pub fn is_on(&self, id: &str) -> bool {
        self.on.iter().any(|on| on == id) && self.goa.iter().any(|g| g == id)
    }

    pub fn next_serial(&mut self) -> u64 {
        self.serial += 1;
        self.serial
    }

    /// What the account shows: nothing when blocked, read only under ICS.
    pub fn shown(&self, account: &str, from: i64, to: i64) -> Vec<Event> {
        let state = self.account(account).map_or("", |a| a.state.as_str());
        if !self.is_on(account) || state == "blocked" {
            return vec![];
        }
        let mut events: Vec<Event> = self
            .events
            .iter()
            .filter(|e| e.account == account && e.start < to && e.end > from)
            .cloned()
            .collect();
        if state == "ics" {
            events.iter_mut().for_each(|e| e.read_only = true);
        }
        events.sort_by_key(|e| (e.start, !e.all_day));
        events
    }

    pub fn snapshot(&self, account: &str) -> (&'static str, Value) {
        let (from, to) = self.window;
        (
            "snapshot",
            json!({ "account": account, "from": from, "to": to, "events": self.shown(account, from, to) }),
        )
    }

    /// One sync of `account`: `calendars` the first time, `snapshot` and
    /// `synced`; an empty snapshot when blocked; nothing when offline or the
    /// account cannot sync.
    pub fn sync(&mut self, account: &str) -> Emits {
        let state = self.account(account).map(|a| a.state.clone()).unwrap_or_default();
        if !self.offline && self.is_on(account) && state == "blocked" {
            return vec![self.snapshot(account)];
        }
        if self.offline || !self.is_on(account) || !matches!(state.as_str(), "ok" | "ics") {
            return vec![];
        }
        let now = chrono::Utc::now().timestamp_millis();
        let mut out = Vec::new();
        if self.announced.insert(account.to_owned()) {
            out.push(("calendars", json!({ "account": account, "calendars": self.calendars_of(account) })));
        }
        if let Some(a) = self.accounts.iter_mut().find(|a| a.id == account) {
            a.synced_at = now;
        }
        out.push(self.snapshot(account));
        out.push(("synced", json!({ "account": account, "at": now })));
        out
    }

    pub fn calendars_of(&self, account: &str) -> Vec<&Calendar> {
        self.calendars.iter().filter(|c| c.account == account).collect()
    }

    pub fn accounts_changed(&self) -> (&'static str, Value) {
        ("accountsChanged", json!({ "accounts": self.goa_accounts() }))
    }
}
