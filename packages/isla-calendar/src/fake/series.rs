//! Updates and removals by scope (`instance`, `following`, `all`) over the
//! fake event list: the series split for `following`, Meet links added or
//! dropped, rules changed, and invites declined instead of deleted.

use std::collections::HashMap;

use super::edit::{
    Undo, apply, end_series_before, insert_series, meet_code, rsvp, scope_ids, stamp, undo_for,
};
use crate::model::{Draft, Event, Meet};

/// What `update` needs besides the target.
pub struct Change<'a> {
    pub draft: &'a Draft,
    pub scope: &'a str,
    /// Add (`true`) or drop (`false`) the Meet link.
    pub meet: Option<bool>,
    pub names: &'a HashMap<String, String>,
    /// Series are expanded until here (ms).
    pub limit: i64,
}

/// Applies `change` to `target_id` and the instances its scope covers;
/// returns the target as saved.
pub fn update(events: &mut Vec<Event>, target_id: &str, change: &Change) -> Option<Event> {
    let mut target = events.iter().find(|e| e.id == target_id)?.clone();
    let mut scope = if target.recurring_event_id.is_some() { change.scope } else { "instance" };
    if scope == "following" {
        target = split(events, &target);
        scope = "all";
    }
    let ids = scope_ids(events, &target, scope);
    let draft = change.draft;
    let shift = draft.start.map_or(0, |s| s - target.start);
    let length = draft.end.map_or(target.end - target.start, |end| end - draft.start.unwrap_or(target.start));
    let seed = target.recurring_event_id.clone().unwrap_or_else(|| target.id.clone());
    for e in events.iter_mut().filter(|e| ids.contains(&e.id)) {
        apply(e, draft, change.names);
        e.start += shift;
        e.end = e.start + length;
        match change.meet {
            Some(true) if e.meet.is_none() => e.meet = Some(meet(&seed)),
            Some(false) => e.meet = None,
            _ => {}
        }
    }
    let saved = events.iter().find(|e| e.id == target.id)?.clone();
    match &draft.recurrence {
        Some(rules) if scope != "instance" || saved.recurring_event_id.is_none() => {
            if *rules == saved.recurrence {
                return Some(saved);
            }
            Some(reseries(events, &saved, &ids, rules, change.limit))
        }
        _ => Some(saved),
    }
}

/// Replaces the instances `ids` by a series of `rules` starting at the
/// earliest of them; returns the instance at `saved`'s start, or the first.
fn reseries(events: &mut Vec<Event>, saved: &Event, ids: &[String], rules: &[String], limit: i64) -> Event {
    let first = events
        .iter()
        .filter(|e| ids.contains(&e.id))
        .min_by_key(|e| e.start)
        .cloned()
        .unwrap_or(saved.clone());
    events.retain(|e| !ids.contains(&e.id));
    let series_id = saved.recurring_event_id.clone().unwrap_or_else(|| saved.id.clone());
    let head = insert_series(events, Event { id: series_id.clone(), ..first }, rules, limit);
    let series = head.recurring_event_id.clone();
    events
        .iter()
        .find(|e| series.is_some() && e.recurring_event_id == series && e.start == saved.start)
        .cloned()
        .unwrap_or(head)
}

/// `following` on an instance: the series ends before `target`, which
/// with every later instance moves to a new series `<series>_R<start>`.
/// Returns the target as it is in the new series.
pub fn split(events: &mut [Event], target: &Event) -> Event {
    let Some(series) = target.recurring_event_id.clone() else { return target.clone() };
    let first =
        events.iter().filter(|e| e.recurring_event_id.as_ref() == Some(&series)).map(|e| e.start).min();
    if first == Some(target.start) {
        return target.clone();
    }
    end_series_before(events, target);
    let new_series = format!("{series}_R{}", stamp(target.start));
    let mut moved = target.clone();
    for e in events
        .iter_mut()
        .filter(|e| e.recurring_event_id.as_ref() == Some(&series) && e.start >= target.start)
    {
        let was = e.id == target.id;
        e.recurring_event_id = Some(new_series.clone());
        e.id = format!("{new_series}_{}", stamp(e.start));
        e.ical_uid = format!("{new_series}@google.com");
        if was {
            moved = e.clone();
        }
    }
    moved
}

/// Removes the scope's instances (an invite I did not organize is declined
/// instead); returns the undo.
pub fn remove(events: &mut Vec<Event>, target: &Event, scope: &str, email: &str) -> Undo {
    let scope = if target.recurring_event_id.is_some() { scope } else { "instance" };
    let undo = undo_for(events, target, scope);
    let ids = scope_ids(events, target, scope);
    if !target.organizer.is_self && !target.attendees.is_empty() {
        for e in events.iter_mut().filter(|e| ids.contains(&e.id)) {
            rsvp(e, email, "declined", "");
        }
        return undo;
    }
    if scope == "following" {
        end_series_before(events, target);
    }
    events.retain(|e| !ids.contains(&e.id));
    undo
}

pub fn meet(seed: &str) -> Meet {
    let code = meet_code(seed);
    Meet { uri: format!("https://meet.google.com/{code}"), code, source: "conferenceData".into() }
}
