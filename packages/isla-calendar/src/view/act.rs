//! The live meeting activity's own state (what LiveCalendar kept as `act`)
//! and the island's actions on it (the `live` request's ops).

use std::collections::BTreeMap;

use anyhow::Result;
use serde::{Deserialize, Serialize};

use super::item::Item;
use crate::proto::{Failure, Req};

pub struct Ended {
    /// The left call's key; None when its event was gone already.
    pub event: Option<String>,
    pub at: i64,
}

#[derive(Clone, Serialize, Deserialize)]
pub struct Arrived {
    pub id: String,
    pub at: i64,
    pub fresh: bool,
}

/// Event ids, each with the local day it was marked on.
pub type Marks = BTreeMap<String, i64>;

/// Joined, left or dismissed, folded, declined, resolved choices and the
/// "both" plan; every id an event id. Kept across a helper restart
/// (keep.rs), all but the ended note.
#[derive(Default, Serialize, Deserialize)]
pub struct Act {
    /// The local day now (the engine sets it before each look).
    pub day: i64,
    pub joined: String,
    pub joined_at: i64,
    #[serde(skip)]
    pub ended: Option<Ended>,
    pub arrived: Option<Arrived>,
    pub declined: Marks,
    pub done: Marks,
    pub resolved: Marks,
    pub later: Marks,
    /// Folded until (id, ms): a snooze or "N min late".
    pub collapsed: Option<(String, i64)>,
    /// The "both" plan: (from, to).
    pub plan: Option<(String, String)>,
}

impl Act {
    /// One op of the `live` request (PROTOCOL.md); `items` is the merged
    /// list, for the left call's event.
    pub fn apply(&mut self, req: &Req, items: &[Item]) -> Result<()> {
        let op = req.str("op")?;
        match op.as_str() {
            "joined" => {
                self.joined = req.str("event")?;
                self.joined_at = req.i64("at")?;
                self.ended = None;
                self.collapsed = None;
            }
            "fold" => self.collapsed = Some((req.str("event")?, req.i64("until")?)),
            "decline" => _ = self.declined.insert(req.str("event")?, self.day),
            "dismiss" => self.dismiss(req.str("event")?),
            "leave" => self.leave(req.i64("at")?, items),
            "switch" => self.switch(),
            "choose" => self.choose(&req.str("a")?, &req.str("b")?, &req.str("pick")?),
            _ => return Err(Failure::new("invalid", format!("unknown live op `{op}`")).into()),
        }
        Ok(())
    }

    /// Drops marks older than yesterday: a meeting is live at most from 10
    /// min before its start to its end, under 8 h later, so it never needs
    /// them again.
    pub fn prune(&mut self) {
        let since = self.day - 1;
        for marks in [&mut self.declined, &mut self.done, &mut self.resolved, &mut self.later] {
            marks.retain(|_, day| *day >= since);
        }
    }

    fn dismiss(&mut self, id: String) {
        if self.collapsed.as_ref().is_some_and(|(c, _)| *c == id) {
            self.collapsed = None;
        }
        self.done.insert(id, self.day);
    }

    fn leave(&mut self, at: i64, items: &[Item]) {
        if self.joined.is_empty() {
            return;
        }
        let joined = std::mem::take(&mut self.joined);
        let event = items.iter().find(|e| e.id == joined).map(|e| e.key.clone());
        self.done.insert(joined, self.day);
        self.ended = Some(Ended { event, at });
    }

    /// Switch: the call ends without its ended note (the join follows).
    fn switch(&mut self) {
        if !self.joined.is_empty() {
            self.done.insert(std::mem::take(&mut self.joined), self.day);
        }
        self.ended = None;
    }

    /// The overlap choice between `a` (shown) and `b`: "later", "both", or
    /// the id kept (the other is declined).
    fn choose(&mut self, a: &str, b: &str, pick: &str) {
        if pick == "later" {
            self.later.insert(a.to_owned(), self.day);
            return;
        }
        self.resolved.insert(a.to_owned(), self.day);
        self.resolved.insert(b.to_owned(), self.day);
        if let Some(arrived) = self.arrived.as_mut().filter(|r| r.id == a) {
            arrived.fresh = false;
        }
        if pick == "both" {
            self.plan = Some((a.to_owned(), b.to_owned()));
        } else {
            self.declined.insert(if pick == b { a } else { b }.to_owned(), self.day);
        }
    }
}
