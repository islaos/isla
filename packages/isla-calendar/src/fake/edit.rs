//! The fake helper's writes over its event list, like Google applies them:
//! RSVP, drafts on one instance / the following ones / the whole series,
//! series creation and splitting, removal and its undo.

use std::collections::HashMap;

use chrono::DateTime;

use crate::ics::{describe, rule, time::local_ms};
use crate::model::{Attendee, Draft, Event, Reminder, Reminders};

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

/// Ends the series of `target` right before it: UNTIL on its rules, for
/// every instance left before it.
pub fn end_series_before(events: &mut [Event], target: &Event) {
    let Some(series) = &target.recurring_event_id else { return };
    let until = stamp(target.start - 1000);
    for e in
        events.iter_mut().filter(|e| e.recurring_event_id.as_ref() == Some(series) && e.start < target.start)
    {
        e.recurrence = with_until(&e.recurrence, &until);
        e.recurrence_text = describe(&e.recurrence, local_day(e.start));
    }
}

/// The rules with COUNT and UNTIL replaced by `UNTIL=until`.
pub fn with_until(rules: &[String], until: &str) -> Vec<String> {
    rules
        .iter()
        .map(|line| match line.strip_prefix("RRULE:") {
            Some(body) => {
                let parts: Vec<&str> = body
                    .split(';')
                    .filter(|p| !p.starts_with("UNTIL=") && !p.starts_with("COUNT="))
                    .collect();
                format!("RRULE:{};UNTIL={until}", parts.join(";"))
            }
            None => line.clone(),
        })
        .collect()
}

/// Applies a draft's fields but the times; guests keep their known answers.
pub fn apply(e: &mut Event, draft: &Draft, names: &HashMap<String, String>) {
    if let Some(v) = &draft.title {
        e.title = v.clone();
    }
    if let Some(v) = &draft.location {
        e.location = v.clone();
    }
    if let Some(v) = &draft.description {
        e.description = v.clone();
    }
    if let Some(v) = draft.all_day {
        e.all_day = v;
    }
    if let Some(guests) = &draft.attendees {
        e.attendees = attendees(e, guests, names);
    }
    if let Some(r) = &draft.reminders {
        e.reminders = match r {
            None => Reminders { use_default: true, overrides: vec![] },
            Some(minutes) => Reminders {
                use_default: false,
                overrides: minutes.iter().map(|m| Reminder { method: "popup".into(), minutes: *m }).collect(),
            },
        };
    }
}

fn attendees(e: &Event, guests: &[String], names: &HashMap<String, String>) -> Vec<Attendee> {
    let mut out: Vec<Attendee> = e.attendees.iter().filter(|a| a.is_self || a.organizer).cloned().collect();
    if out.is_empty() && !guests.is_empty() {
        let o = &e.organizer;
        let response = "accepted".to_owned();
        out.push(Attendee {
            email: o.email.clone(),
            response_status: response,
            organizer: true,
            is_self: o.is_self,
            ..Attendee::default()
        });
    }
    for email in guests {
        if out.iter().any(|a| a.email.eq_ignore_ascii_case(email)) {
            continue;
        }
        let known = e.attendees.iter().find(|a| a.email.eq_ignore_ascii_case(email)).cloned();
        out.push(known.unwrap_or_else(|| Attendee {
            email: email.clone(),
            display_name: names.get(&email.to_ascii_lowercase()).cloned().unwrap_or_default(),
            response_status: "needsAction".into(),
            ..Attendee::default()
        }));
    }
    if guests.is_empty() {
        out.clear();
    }
    out
}

/// Inserts `first` as a single event, or with `rules` as a series expanded
/// until `limit` (local wall times); returns the first instance.
pub fn insert_series(events: &mut Vec<Event>, first: Event, rules: &[String], limit: i64) -> Event {
    let parsed: Vec<_> = rules.iter().filter_map(|l| rule::parse(l)).collect();
    let Some(start) =
        DateTime::from_timestamp_millis(first.start).map(|t| t.with_timezone(&chrono::Local).naive_local())
    else {
        return first;
    };
    if parsed.is_empty() {
        let single =
            Event { recurring_event_id: None, recurrence: vec![], recurrence_text: String::new(), ..first };
        events.push(single.clone());
        return single;
    }
    let length = first.end - first.start;
    let mut starts: Vec<_> = parsed.iter().flat_map(|r| rule::expand(r, start, &local_ms, limit)).collect();
    starts.sort();
    starts.dedup();
    let text = describe(rules, Some(start.date()));
    let instances: Vec<Event> = starts
        .into_iter()
        .map(|at| {
            let ms = local_ms(at);
            let id = format!("{}_{}", first.id, stamp(ms));
            let recurring_event_id = Some(first.id.clone());
            let (recurrence, recurrence_text) = (rules.to_vec(), text.clone());
            Event {
                id,
                recurring_event_id,
                start: ms,
                end: ms + length,
                recurrence,
                recurrence_text,
                ..first.clone()
            }
        })
        .collect();
    let head = instances.first().cloned().unwrap_or(first);
    events.extend(instances);
    head
}

/// `20261006T130000Z`.
pub fn stamp(ms: i64) -> String {
    DateTime::from_timestamp_millis(ms).unwrap_or_default().format("%Y%m%dT%H%M%SZ").to_string()
}

pub fn local_day(ms: i64) -> Option<chrono::NaiveDate> {
    DateTime::from_timestamp_millis(ms).map(|t| t.with_timezone(&chrono::Local).date_naive())
}

/// A made-up but stable Meet code (`abc-defg-hij`) for `seed`.
pub fn meet_code(seed: &str) -> String {
    let mut h: u64 = 0xcbf2_9ce4_8422_2325;
    for b in seed.bytes() {
        h = (h ^ u64::from(b)).wrapping_mul(0x0100_0000_01b3);
    }
    let mut code = String::new();
    for i in 0..10 {
        if i == 3 || i == 7 {
            code.push('-');
        }
        code.push(char::from(b'a' + (h % 26) as u8));
        h = (h / 26) ^ h.rotate_left(17);
    }
    code
}
