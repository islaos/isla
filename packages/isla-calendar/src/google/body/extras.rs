//! The smaller write inputs: the Meet create request, the write query
//! (`conferenceDataVersion`, `sendUpdates`), the RSVP patch and the local
//! zone Google needs for recurring events.

use std::sync::atomic::{AtomicU64, Ordering};

use serde_json::{Value, json};

use crate::google::calls::send_updates;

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
