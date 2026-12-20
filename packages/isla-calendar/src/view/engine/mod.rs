//! The derived view's state, with no I/O: the island's copy of the events,
//! the merged list, the agenda and the live meeting, and the events
//! (`view`, `agenda`, `live`) each change sends. Time comes in as `now`.

mod looks;

use std::path::PathBuf;

use serde_json::{Value, json};

use super::act::Act;
use super::agenda::{self, Agenda};
use super::item::Item;
use super::keep;

use super::merge::{self, Merged};
use super::mirror::Mirror;
use super::time::zone::Zone;
use crate::proto::Req;

/// Events to send: (name, fields).
pub type Emits = Vec<(&'static str, Value)>;

/// How soon to look again after a switch (the old tick's second).
const SOON_MS: i64 = 1000;

pub struct Engine {
    pub mirror: Mirror,
    pub act: Act,
    pub dnd: bool,
    pub(super) zone: Zone,
    pub(super) merged: Merged,
    pub(super) rev: u64,
    pub(super) agenda: Agenda,
    /// The last `live` event sent, to send only changes.
    pub(super) live: Option<Value>,
    /// A look owed soon (after a switch).
    pub(super) soon: Option<i64>,
    /// Where the activity is kept, and what was written last.
    keep: Option<(PathBuf, String)>,
}

impl Engine {
    pub fn new(zone: Zone) -> Engine {
        Engine {
            mirror: Mirror::default(),
            act: Act::default(),
            dnd: false,
            zone,
            merged: Merged::default(),
            rev: 0,
            agenda: Agenda::default(),
            live: None,
            soon: None,
            keep: None,
        }
    }

    /// Keeps the activity in `path` from now on, starting from what it
    /// holds (keep.rs).
    pub fn keep_in(&mut self, path: PathBuf, now: i64) {
        self.act = keep::load(&path, self.zone.day_of(now));
        self.keep = Some((path, String::new()));
    }

    /// The activity's day moved to `now`'s, old marks pruned.
    pub(super) fn today(&mut self, now: i64) {
        self.act.day = self.zone.day_of(now);
        self.act.prune();
    }

    /// Writes the activity when it changed since the last write; not on a
    /// partial copy, whose state may lack what the full data restores.
    pub(super) fn persist(&mut self) {
        if !self.mirror.complete() {
            return;
        }
        let Some((path, last)) = &mut self.keep else { return };
        let json = serde_json::to_string(&self.act).unwrap_or_default();
        if json != *last {
            keep::save(path, &json);
            *last = json;
        }
    }

    #[cfg(test)]
    pub fn items(&self) -> &[Item] {
        &self.merged.items
    }

    /// One op of the `live` request on the activity; false when the island
    /// looks again only later: a switch's join follows at once, and a
    /// failed one shows within a second, as the old 1 s tick showed it.
    pub fn act(&mut self, req: &Req, now: i64) -> anyhow::Result<bool> {
        let quiet = req.str("op").is_ok_and(|op| op == "switch");
        self.today(now);
        self.act.apply(req, &self.merged.items)?;
        self.persist();
        if quiet {
            self.soon = Some(now + SOON_MS);
        }
        Ok(!quiet)
    }

    /// After the mirror changed: the list merged again and sent whole,
    /// with its agenda, then the live meeting if it changed.
    pub fn rebuild(&mut self, now: i64) -> Emits {
        self.merged = merge::merge(self.mirror.visible(), &self.zone);
        self.rev += 1;
        self.agenda = agenda::at(&self.merged.items, &self.zone, now);
        let view = json!({
            "rev": self.rev,
            "events": self.merged.items.iter().map(|e| e.key.as_str()).collect::<Vec<_>>(),
            "overlaps": self.merged.overlaps,
            "days": agenda::days(&self.merged.items, &self.zone, self.mirror.window()),
            "agenda": self.agenda_json(),
        });
        let mut out = vec![("view", view)];
        out.extend(self.live(now));
        out
    }

    /// `remove`'s local drop (CalendarWrites.reach): the event, or the
    /// shown instances of its series it reaches; (id, account) pairs.
    pub fn reach(&self, id: &str, scope: &str) -> Vec<(String, String)> {
        let items = &self.merged.items;
        let Some(e) = items.iter().find(|x| x.id == id) else { return vec![] };
        let pair = |x: &Item| (x.id.clone(), x.account.clone());
        if e.series.is_empty() || scope == "instance" {
            return vec![pair(e)];
        }
        let hit = |x: &&Item| x.series == e.series && (scope == "all" || x.start >= e.start);
        items.iter().filter(hit).map(pair).collect()
    }
}
