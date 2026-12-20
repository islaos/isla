//! The undo table: what each `remove` left behind, and `restore`, which
//! replays it. A deleted event comes back through `events.import` under
//! its old `iCalUID`, a cut series gets its old rules back, a cancelled
//! instance is confirmed again, an invite that was declined instead gets
//! its old answer.

use std::collections::HashMap;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{LazyLock, Mutex, PoisonError};

use anyhow::Result;
use serde_json::Value;

use super::{answer, noted};
use crate::google::calls::{import_event, patch_event, send_updates};
use crate::proto::{Failure, Req};
use crate::sync::api;

/// How to put back what a `remove` took.
pub(super) enum Action {
    Import(Value),
    Patch { event: String, body: Value, notify: bool },
}

pub(super) struct Undo {
    pub(super) account: String,
    pub(super) calendar: String,
    pub(super) action: Action,
}

static UNDO: LazyLock<Mutex<HashMap<String, Undo>>> = LazyLock::new(Mutex::default);

pub(super) fn keep(undo: Undo) -> String {
    static NEXT: AtomicU64 = AtomicU64::new(1);
    let token = format!("undo_{}", NEXT.fetch_add(1, Ordering::Relaxed));
    UNDO.lock().unwrap_or_else(PoisonError::into_inner).insert(token.clone(), undo);
    token
}

pub fn restore(req: &Req) -> Result<Value> {
    let token = req.str("undo")?;
    let undo = UNDO.lock().unwrap_or_else(PoisonError::into_inner).remove(&token);
    let Some(Undo { account, calendar, action }) = undo else {
        return Err(Failure::new("notFound", format!("unknown undo `{token}`")).into());
    };
    let api = api();
    let saved = match &action {
        Action::Import(body) => import_event(api, &account, &calendar, body),
        Action::Patch { event, body, notify } => {
            patch_event(api, &account, &calendar, event, body, &[("sendUpdates", send_updates(*notify))])
        }
    };
    answer(&account, &calendar, &noted(&account, saved)?)
}
