//! A draft applied to a fake event, and the UNTIL that ends a series.

use std::collections::HashMap;

use crate::ics::describe;
use crate::model::{Attendee, Draft, Event, Reminder, Reminders};

use super::instances::{local_day, stamp};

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
fn with_until(rules: &[String], until: &str) -> Vec<String> {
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
