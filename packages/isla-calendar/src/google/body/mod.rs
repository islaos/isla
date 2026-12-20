//! Request bodies for writes: a draft as event JSON (only its given
//! fields), with its times, guests and reminders. The Meet request, RSVP
//! patch and write query live in `extras` and are re-exported here.

mod extras;

use chrono::{Duration, Local, TimeZone};
use serde_json::{Map, Value, json};

use super::convert::time;
use crate::model::Draft;
use crate::proto::Failure;
pub use extras::{local_zone, meet_request, rsvp_body, write_query};

/// The event JSON for a draft: the fields it gives, with times completed
/// from `base` (the event being edited) when the draft moves only one end.
pub fn draft_body(draft: &Draft, base: Option<&Value>, zone: &str) -> Result<Value, Failure> {
    let mut body = Map::new();
    let texts =
        [("summary", &draft.title), ("location", &draft.location), ("description", &draft.description)];
    for (key, value) in texts {
        if let Some(value) = value {
            body.insert(key.into(), json!(value));
        }
    }
    if draft.start.is_some() || draft.end.is_some() || draft.all_day.is_some() {
        let base = base.unwrap_or(&Value::Null);
        let old_start = time(&base["start"]);
        let start = draft.start.or(old_start.map(|t| t.0));
        let end = draft.end.or(time(&base["end"]).map(|t| t.0));
        let all_day = draft.all_day.or(old_start.map(|t| t.1)).unwrap_or(false);
        let (Some(start), Some(end)) = (start, end) else {
            return Err(Failure::new("invalid", "the draft needs a start and an end"));
        };
        if end < start {
            return Err(Failure::new("invalid", "the event ends before it starts"));
        }
        body.insert("start".into(), time_json(start, all_day, zone, false));
        body.insert("end".into(), time_json(end, all_day, zone, true));
    }
    if let Some(emails) = &draft.attendees {
        body.insert("attendees".into(), attendees(emails, base));
    }
    if let Some(reminders) = &draft.reminders {
        body.insert("reminders".into(), reminders_json(reminders.as_deref()));
    }
    if let Some(recurrence) = &draft.recurrence {
        body.insert("recurrence".into(), json!(recurrence));
    }
    Ok(Value::Object(body))
}

/// `{"dateTime", "timeZone"}`, or `{"date"}` for all day (an end is
/// exclusive: the day after the last one).
pub fn time_json(ms: i64, all_day: bool, zone: &str, is_end: bool) -> Value {
    let local = Local.timestamp_millis_opt(ms).single().unwrap_or_default();
    if !all_day {
        return json!({ "dateTime": local.to_rfc3339_opts(chrono::SecondsFormat::Secs, false), "timeZone": zone });
    }
    let day = if is_end {
        // The last day the event covers, plus one.
        Local.timestamp_millis_opt(ms - 1).single().unwrap_or_default().date_naive() + Duration::days(1)
    } else {
        local.date_naive()
    };
    json!({ "date": day.format("%Y-%m-%d").to_string() })
}

/// The new list of attendees: emails, keeping what Google knows of the
/// ones already invited (their response, name, flags).
fn attendees(emails: &[String], base: Option<&Value>) -> Value {
    let known = base.and_then(|b| b["attendees"].as_array());
    let mut list: Vec<Value> = emails
        .iter()
        .map(|email| {
            known
                .and_then(|people| people.iter().find(|p| p["email"].as_str() == Some(email)))
                .cloned()
                .unwrap_or_else(|| json!({ "email": email }))
        })
        .collect();
    // Rooms and the organizer stay: the draft lists people only.
    for person in known.into_iter().flatten() {
        let keep = person["resource"].as_bool() == Some(true) || person["organizer"].as_bool() == Some(true);
        if keep && !emails.iter().any(|e| person["email"].as_str() == Some(e)) {
            list.push(person.clone());
        }
    }
    Value::Array(list)
}

/// Popup minutes, `[]` for none, `None` for the calendar's default.
fn reminders_json(minutes: Option<&[i64]>) -> Value {
    match minutes {
        None => json!({ "useDefault": true }),
        Some(list) => {
            let overrides: Vec<Value> =
                list.iter().map(|m| json!({ "method": "popup", "minutes": m })).collect();
            json!({ "useDefault": false, "overrides": overrides })
        }
    }
}
