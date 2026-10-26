//! Parity with the island's old JavaScript: `parity.json` holds cases
//! (events, agenda moments, a timeline of the island's actions) and what
//! the pre-port `shape.js` merge, `queries.js` and `live/machine.js`
//! answered on them, run in Qt 6.11's QML engine as LiveCalendar and
//! IslandBridge drove them (its 1 s tick included), per time zone.
//!
//! The answers were recorded with the old sorts made stable and the merge
//! ties broken by key, as the helper sorts; `v4` is the plain old JS's
//! order, which may differ only between events its comparator tied.
//! Events are packed as [id, account, calendar, title, start, end, flags,
//! series], flags 1 all day, 2 meet link, 4 declined, 8 focus time,
//! 16 cancelled; events elsewhere are indices into that list.

use std::cmp::Ordering;

use chrono_tz::Tz;
use serde_json::{Value, json};

use super::super::agenda;
use super::super::engine::Engine;
use super::super::item::Item;
use super::super::merge;
use super::super::mirror::Mirror;
use super::super::time::zone::Zone;
use super::island::Island;

const CASES: &str = include_str!("parity.json");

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

fn keys_at(case: &Value, list: &Value) -> Vec<String> {
    let events = case["events"].as_array().unwrap();
    list.as_array().unwrap().iter().map(|i| key_of(&events[i.as_u64().unwrap() as usize])).collect()
}

fn check_merge(case: &Value, engine: &Engine, view: &Value) {
    let order: Vec<String> =
        view["events"].as_array().unwrap().iter().map(|k| k.as_str().unwrap().to_owned()).collect();
    assert_eq!(order, keys_at(case, &case["expect"]["order"]), "{}: order", case["name"]);
    let events = case["events"].as_array().unwrap();
    let overlaps: Vec<Value> = view["overlaps"]
        .as_array()
        .unwrap()
        .iter()
        .map(|pair| {
            let i = pair[0].as_u64().unwrap() as usize;
            let at = events.iter().position(|e| key_of(e) == order[i]).unwrap();
            let ids: Vec<&str> = pair[1]
                .as_array()
                .unwrap()
                .iter()
                .map(|j| engine.items()[j.as_u64().unwrap() as usize].id.as_str())
                .collect();
            json!([at, ids])
        })
        .collect();
    assert_eq!(Value::Array(overlaps), case["expect"]["overlaps"], "{}: overlaps", case["name"]);
}

/// Every agenda moment of the case, in the case's order; the expected
/// list keeps only changes (indices into the merged order), each at the
/// moment it first appears. The view's `days` must answer today and
/// tomorrow as the agenda does.
fn check_agenda(case: &Value, engine: &Engine) {
    let zone = zone(case);
    let want = case["expect"]["agenda"].as_array().unwrap();
    let days = agenda::days(engine.items(), &zone, None);
    let day = |t: i64| {
        let start = zone.day_start(t);
        days.iter().find(|(d, _)| *d == start).map(|(_, list)| list.clone()).unwrap_or_default()
    };
    let mut p = 0;
    for t in case["agenda"].as_array().unwrap() {
        let at = t.as_i64().unwrap();
        if want.get(p + 1).is_some_and(|w| w[0] == *t) {
            p += 1;
        }
        let a = agenda::at(engine.items(), &zone, at);
        let got = json!([want[p][0], a.today, a.tomorrow, a.next]);
        assert_eq!(got, want[p], "{}: agenda at {at}", case["name"]);
        let today = zone.day_start(at - at.rem_euclid(60_000));
        assert_eq!(day(today), a.today, "{}: days, today at {at}", case["name"]);
        assert_eq!(day(zone.add_days(today, 1)), a.tomorrow, "{}: days, tomorrow at {at}", case["name"]);
    }
    // And `on` at midday of every day the events span, a day either side
    // (the agenda's today is `on` of a day start: the same lookup above).
    let items = engine.items();
    let first = items.iter().map(|e| zone.day_of(e.start)).min().unwrap_or(0);
    let last = items.iter().map(|e| zone.day_of(e.end)).max().unwrap_or(0);
    for n in first - 1..=last + 1 {
        let noon = zone.start_of_day(n) + 12 * 3_600_000;
        assert_eq!(day(noon), agenda::on(items, &zone, noon), "{}: days at {noon}", case["name"]);
    }
}

/// The plain old JS's order against the helper's: every pair in another
/// order must be one the old comparator tied. Returns how many.
fn check_ties(case: &Value, engine: &Engine) -> usize {
    let zone = zone(case);
    let items: Vec<&Item> = engine.items().iter().collect();
    let position = |key: &str| items.iter().position(|e| e.key == key).unwrap();
    let v4: Vec<usize> = keys_at(case, &case["v4"]).iter().map(|k| position(k)).collect();
    let mut reversed = 0;
    for (n, &a) in v4.iter().enumerate() {
        for &b in &v4[n + 1..] {
            if a > b {
                let (x, y) = (items[a], items[b]);
                let old = merge::compare(x, zone.day_of(x.start), y, zone.day_of(y.start));
                assert_eq!(old, Ordering::Equal, "{}: {} and {} swapped", case["name"], x.key, y.key);
                reversed += 1;
            }
        }
    }
    reversed
}

#[test]
fn matches_the_old_javascript() {
    let cases: Vec<Value> = serde_json::from_str(CASES).unwrap();
    assert_eq!(cases.len(), 9);
    let mut ties = 0;
    for case in &cases {
        let raws: Vec<Value> = case["events"].as_array().unwrap().iter().map(raw).collect();
        let mut engine = Engine::new(zone(case));
        load(&mut engine, &raws);
        let from = case["sim"]["from"].as_i64().unwrap();
        let first = engine.rebuild(from);
        check_merge(case, &engine, &first[0].1);
        check_agenda(case, &engine);
        ties += check_ties(case, &engine);
        Island::new(case, engine, raws).replay(first);
    }
    eprintln!("pairs the old comparator tied and V4 ordered otherwise: {ties}");
}
