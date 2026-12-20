//! The fake helper's writes over its event list, like Google applies them:
//! RSVP, scopes and the undo of a write; the drafts live in `fields`, the
//! series creation in `instances`.

mod checks;
mod fields;
mod instances;

use crate::model::{Attendee, Event};

/// What `restore` puts back: the events as they were before a write.
#[derive(Clone, Debug)]
pub struct Undo {
    pub account: String,
    pub target: String,
    pub before: Vec<Event>,
    /// The series whose current instances are replaced by `before`.
    pub series: Option<String>,
}

/// Sets my response on `e`: `myResponse` and the self attendee (added when
/// missing) with `comment`.
pub fn rsvp(e: &mut Event, email: &str, response: &str, comment: &str) {
    e.my_response = response.to_owned();
    match e.attendees.iter_mut().find(|a| a.is_self) {
        Some(me) => {
            me.response_status = response.to_owned();
            me.comment = comment.to_owned();
        }
        None => e.attendees.push(Attendee {
            email: email.to_owned(),
            response_status: response.to_owned(),
            is_self: true,
            comment: comment.to_owned(),
            ..Attendee::default()
        }),
    }
}

/// The ids of the events a scope covers, the target included.
pub fn scope_ids(events: &[Event], target: &Event, scope: &str) -> Vec<String> {
    let Some(series) = &target.recurring_event_id else { return vec![target.id.clone()] };
    events
        .iter()
        .filter(|e| e.recurring_event_id.as_ref() == Some(series))
        .filter(|e| match scope {
            "all" => true,
            "following" => e.start >= target.start,
            _ => e.id == target.id,
        })
        .map(|e| e.id.clone())
        .collect()
}

/// The undo of a write about to touch `ids` (and, for a series scope, the
/// series' other instances).
pub fn undo_for(events: &[Event], target: &Event, scope: &str) -> Undo {
    let series = target.recurring_event_id.clone().filter(|_| scope != "instance");
    let before = events
        .iter()
        .filter(|e| e.id == target.id || (series.is_some() && e.recurring_event_id == series))
        .cloned()
        .collect();
    Undo { account: target.account.clone(), target: target.id.clone(), before, series }
}

/// Puts `undo.before` back; returns the target as restored.
pub fn restore(events: &mut Vec<Event>, undo: &Undo) -> Option<Event> {
    events.retain(|e| {
        let replaced = undo.before.iter().any(|b| b.id == e.id);
        !replaced && (undo.series.is_none() || e.recurring_event_id != undo.series)
    });
    events.extend(undo.before.iter().cloned());
    undo.before.iter().find(|e| e.id == undo.target).cloned()
}

pub use fields::{apply, end_series_before};
pub use instances::{insert_series, meet_code, stamp};
