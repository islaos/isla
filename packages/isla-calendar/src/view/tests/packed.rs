//! The parity cases' packed events: the wire's Event from one, its key, and the island's copy loaded from them.

use serde_json::{Value, json};

use super::super::engine::Engine;
use super::super::mirror::Mirror;
use super::super::time::zone::Zone;
use chrono_tz::Tz;

pub fn zone(case: &Value) -> Zone {
    Zone::named(case["tz"].as_str().unwrap().parse::<Tz>().unwrap())
}

/// A packed event as the wire's Event.
pub fn raw(e: &Value) -> Value {
    let flags = e[6].as_u64().unwrap();
    let on = |bit: u64| flags & bit != 0;
    json!({
        "id": e[0], "account": e[1], "calendar": e[2], "title": e[3], "start": e[4], "end": e[5],
        "allDay": on(1),
        "meet": if on(2) { json!({ "uri": "https://meet.google.com/x" }) } else { Value::Null },
        "myResponse": if on(4) { "declined" } else { "accepted" },
        "eventType": if on(8) { "focusTime" } else { "default" },
        "status": if on(16) { "cancelled" } else { "confirmed" },
        "recurringEventId": if e[7] == "" { Value::Null } else { e[7].clone() },
    })
}

pub fn key_of(e: &Value) -> String {
    format!("{}\n{}\n{}", e[1].as_str().unwrap(), e[2].as_str().unwrap(), e[0].as_str().unwrap())
}

/// The events as the island holds them: one snapshot per account, every
/// calendar shown, accounts in their first appearance's order.
pub fn load(engine: &mut Engine, raws: &[Value]) {
    let mut accounts: Vec<String> = Vec::new();
    for e in raws {
        let a = e["account"].as_str().unwrap().to_owned();
        if !accounts.contains(&a) {
            accounts.push(a);
        }
    }
    engine.mirror = Mirror::default();
    let mut shown = Vec::new();
    for a in &accounts {
        let events: Vec<&Value> = raws.iter().filter(|e| e["account"] == **a).collect();
        let calendars: Vec<&Value> = events.iter().map(|e| &e["calendar"]).collect();
        shown.push(json!({ "id": a, "calendars": calendars }));
        engine.mirror.snapshot(&json!({ "account": a, "events": events }));
    }
    engine.mirror.show(&Value::Array(shown), true);
}
