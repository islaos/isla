//! The helper's copy of the island's events: what it shows, and the
//! writes and removals it takes in like CalendarModel does.

use serde_json::{Value, json};

use super::super::engine::Engine;
use super::super::time::zone::Zone;

fn raw(account: &str, calendar: &str, id: &str, start: i64) -> Value {
    json!({ "id": id, "account": account, "calendar": calendar, "title": id, "start": start,
            "end": start + 1_800_000, "recurringEventId": "series", "status": "confirmed" })
}

fn engine() -> Engine {
    let mut e = Engine::new(Zone::named(chrono_tz::UTC));
    let h = 3_600_000;
    // b's s1 half an hour after a's: no tie for V4's unstable sort.
    let b = [raw("b", "main", "s1", 9 * h + h / 2), raw("b", "main", "s2", 33 * h)];
    e.mirror.snapshot(&json!({ "account": "b", "events": b }));
    let mut gone = raw("a", "main", "x", 10 * h);
    gone["status"] = json!("cancelled");
    let events =
        [raw("a", "main", "s1", 9 * h), raw("a", "hidden", "y", 11 * h), gone, raw("a", "main", "z", 8 * h)];
    e.mirror.snapshot(&json!({ "account": "a", "events": events }));
    e.mirror.show(&json!([{ "id": "a", "calendars": ["main"] }, { "id": "b", "calendars": ["main"] }]), true);
    e.rebuild(0);
    e
}

fn keys(e: &Engine) -> Vec<String> {
    e.items().iter().map(|i| i.key.replace('\n', "/")).collect()
}

#[test]
fn shows_only_shown_calendars_and_live_events_merged_by_start() {
    assert_eq!(keys(&engine()), ["a/main/z", "a/main/s1", "b/main/s1", "b/main/s2"]);
}

#[test]
fn a_write_replaces_its_event_and_one_without_a_snapshot_is_ignored() {
    let mut e = engine();
    let mut moved = raw("a", "main", "z", 12 * 3_600_000);
    moved["myResponse"] = json!("declined");
    e.mirror.patch(&moved);
    e.mirror.patch(&raw("c", "main", "w", 0));
    e.rebuild(0);
    assert_eq!(keys(&e), ["a/main/s1", "b/main/s1", "a/main/z", "b/main/s2"]);
    assert!(e.items()[2].declined);
}

#[test]
fn a_removal_reaches_what_the_island_drops() {
    let e = engine();
    let pairs =
        |v: Vec<(String, String)>| v.into_iter().map(|(id, a)| format!("{a}/{id}")).collect::<Vec<_>>();
    assert_eq!(pairs(e.reach("s1", "instance")), ["a/s1"]);
    assert_eq!(pairs(e.reach("s1", "following")), ["a/s1", "b/s1", "b/s2"]);
    assert_eq!(pairs(e.reach("z", "all")), ["a/z", "a/s1", "b/s1", "b/s2"]);
    assert!(e.reach("missing", "all").is_empty());
}

#[test]
fn days_stay_inside_the_synced_window_for_an_event_ending_decades_out() {
    let (day, h) = (86_400_000, 3_600_000);
    let mut e = Engine::new(Zone::named(chrono_tz::UTC));
    let mut away = raw("a", "main", "away", 10 * h);
    away["end"] = json!(40 * 365 * day);
    let events = [away, raw("a", "main", "s1", 3 * day + 9 * h)];
    e.mirror.snapshot(&json!({ "account": "a", "from": -7 * day, "to": 60 * day, "events": events }));
    e.mirror.show(&json!([{ "id": "a", "calendars": ["main"] }]), true);
    let view = e.rebuild(0).remove(0).1;
    let days = view["days"].as_array().unwrap();
    // The window's days, one either side: day 0 to day 61.
    assert_eq!(days.len(), 62);
    assert_eq!(days.last().unwrap()[0], json!(61 * day));
    // Inside it, each day is still every event overlapping it.
    assert_eq!(days[3], json!([3 * day, [0, 1]]));
    assert_eq!(days[40], json!([40 * day, [0]]));
}
