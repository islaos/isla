//! The island's copy of the events, kept in step with CalendarModel: the
//! snapshots as sent, the writes it patches in and the removals it drops,
//! and which accounts and calendars it shows (the `view` request).

use std::collections::{HashMap, HashSet};

use serde_json::Value;

use super::item::Item;

#[derive(Default)]
pub struct Mirror {
    /// Account id to its last snapshot's events, in CalendarModel's order.
    snapshots: HashMap<String, Vec<Item>>,
    /// Account id to its last snapshot's synced window [from, to), when
    /// it said.
    windows: HashMap<String, (i64, i64)>,
    /// The shown accounts in the island's order, each with its shown
    /// calendars.
    shown: Vec<(String, HashSet<String>)>,
    /// The last `view` request's `complete`: the island had its accounts,
    /// their calendars and every first snapshot (none came: false).
    complete: bool,
}

impl Mirror {
    /// A `snapshot` event's fields: the account's events and window,
    /// replaced.
    pub fn snapshot(&mut self, fields: &Value) {
        let Some(account) = fields["account"].as_str() else { return };
        let events = fields["events"].as_array().map_or(&[][..], Vec::as_slice);
        self.snapshots.insert(account.to_owned(), events.iter().filter_map(Item::from_value).collect());
        match (fields["from"].as_i64(), fields["to"].as_i64()) {
            (Some(from), Some(to)) => self.windows.insert(account.to_owned(), (from, to)),
            _ => self.windows.remove(account),
        };
    }

    /// The span of the shown accounts' synced windows, or None while one
    /// of them has a snapshot without one.
    pub fn window(&self) -> Option<(i64, i64)> {
        let mut span: Option<(i64, i64)> = None;
        for (account, _) in &self.shown {
            if !self.snapshots.contains_key(account) {
                continue;
            }
            let (from, to) = *self.windows.get(account)?;
            span = Some(span.map_or((from, to), |(f, t)| (f.min(from), t.max(to))));
        }
        span
    }

    /// A write's saved Event (`CalendarModel.patch`): out of its account's
    /// snapshot, then back in at its end.
    pub fn patch(&mut self, raw: &Value) {
        let Some(item) = Item::from_value(raw) else { return };
        self.drop(&item.id, &item.account);
        if let Some(events) = self.snapshots.get_mut(&item.account) {
            events.push(item);
        }
    }

    /// `CalendarModel.drop`: every event with `id` in the account's snapshot.
    pub fn drop(&mut self, id: &str, account: &str) {
        if let Some(events) = self.snapshots.get_mut(account) {
            events.retain(|e| e.id != id);
        }
    }

    /// The `view` request: `accounts` [{id, calendars: [id]}], and
    /// `complete`.
    pub fn show(&mut self, accounts: &Value, complete: bool) {
        self.shown = accounts
            .as_array()
            .map_or(&[][..], Vec::as_slice)
            .iter()
            .filter_map(|a| {
                let id = a["id"].as_str()?.to_owned();
                let calendars = a["calendars"].as_array()?.iter().filter_map(Value::as_str);
                Some((id, calendars.map(str::to_owned).collect()))
            })
            .collect();
        self.complete = complete;
    }

    /// The island said its data is all there: before that the copy may
    /// lack events it will have (a call in progress would look over). The
    /// helper sent every snapshot the island had before its `view`, so it
    /// has them too.
    pub fn complete(&self) -> bool {
        self.complete
    }

    /// `CalendarModel.visibleEvents`: shown accounts with a snapshot, in
    /// order, their events on shown calendars, cancelled ones left out.
    pub fn visible(&self) -> Vec<Item> {
        let mut out = Vec::new();
        for (account, calendars) in &self.shown {
            let Some(events) = self.snapshots.get(account) else { continue };
            out.extend(events.iter().filter(|e| calendars.contains(&e.calendar) && !e.cancelled).cloned());
        }
        out
    }
}
