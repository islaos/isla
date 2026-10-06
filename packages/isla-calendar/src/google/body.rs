//! Request bodies and queries for writes: a draft as event JSON (only its
//! given fields), the Meet create request, the RSVP patch, and the write
//! query (`conferenceDataVersion`, `sendUpdates`).

use std::sync::atomic::{AtomicU64, Ordering};

use chrono::{Duration, Local, TimeZone};
use serde_json::{Map, Value, json};

use super::calls::send_updates;
use super::convert::time;
use crate::model::Draft;
use crate::proto::Failure;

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

/// `conferenceData` asking Google for a new Meet link.
pub fn meet_request() -> Value {
    json!({ "createRequest": { "requestId": request_id(), "conferenceSolutionKey": { "type": "hangoutsMeet" } } })
}

/// Unique per call: time, process and a counter.
fn request_id() -> String {
    static COUNTER: AtomicU64 = AtomicU64::new(0);
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default();
    format!("isla-{}-{}-{}", now.as_nanos(), std::process::id(), COUNTER.fetch_add(1, Ordering::Relaxed))
}

/// The query of a create or update: conference data on, invites per `notify`.
pub fn write_query(notify: bool) -> Vec<(&'static str, String)> {
    vec![("conferenceDataVersion", "1".to_owned()), ("sendUpdates", send_updates(notify))]
}

/// The RSVP patch: every attendee as Google has them, the self one (or the
/// account's address) with the new `responseStatus` and `comment`.
pub fn rsvp_body(event: &Value, email: &str, response: &str, comment: Option<&str>) -> Value {
    let mut people: Vec<Value> = event["attendees"].as_array().cloned().unwrap_or_default();
    let found = people
        .iter()
        .position(|p| p["self"].as_bool() == Some(true))
        .or_else(|| people.iter().position(|p| p["email"].as_str() == Some(email)));
    let index = found.unwrap_or_else(|| {
        people.push(json!({ "email": email }));
        people.len() - 1
    });
    let me = &mut people[index];
    me["responseStatus"] = json!(response);
    if let Some(comment) = comment {
        me["comment"] = json!(comment);
    }
    json!({ "attendees": people })
}

/// The local IANA zone (`TZ`, else `/etc/localtime`'s target), "UTC" when
/// neither names one. Google needs it for recurring events.
pub fn local_zone() -> String {
    let from_env = std::env::var("TZ").ok().map(|tz| tz.trim_start_matches(':').to_owned());
    let from_link = || {
        let target = std::fs::read_link("/etc/localtime").ok()?;
        let text = target.to_string_lossy().into_owned();
        text.split_once("zoneinfo/").map(|(_, zone)| zone.to_owned())
    };
    from_env
        .filter(|zone| zone.parse::<chrono_tz::Tz>().is_ok())
        .or_else(from_link)
        .filter(|zone| zone.parse::<chrono_tz::Tz>().is_ok())
        .unwrap_or_else(|| "UTC".to_owned())
}
