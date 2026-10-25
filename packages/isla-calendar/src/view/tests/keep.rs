//! The live meeting activity across a helper restart.

use serde_json::{Value, json};

use super::super::engine::{Emits, Engine};
use super::super::time::zone::{DAY, Zone};
use crate::proto::Req;

const T: i64 = 100 * DAY + 10 * 3_600_000;

fn meeting(account: &str, id: &str) -> Value {
    json!({ "id": id, "account": account, "calendar": "c", "title": id, "start": T, "end": T + 1_800_000,
            "meet": { "uri": "https://meet.google.com/x" }, "myResponse": "accepted" })
}

fn phase(emits: &Emits) -> Option<String> {
    let live = emits.iter().rev().find(|(name, _)| *name == "live")?;
    Some(live.1["meeting"]["phase"].as_str().unwrap_or("none").to_owned())
}

/// The order a helper start sees: its first look, the island's first
/// `view` (accounts not known yet), its accounts without their calendars,
/// a cached snapshot, the calendars, then the other account's snapshot
/// and the `view` that says the data is complete. Until the meeting's
/// event is back the call shows as nothing, never as a meeting to join;
/// returns the last phase pushed.
fn start_over(engine: &mut Engine) -> Option<String> {
    let now = T + 60_000;
    let mut last = None;
    let mut look = |emits: Emits| {
        if let Some(p) = phase(&emits) {
            assert!(p == "none" || p == "call", "{p} pushed while the call is held");
            last = Some(p);
        }
    };
    look(engine.tick(now));
    engine.mirror.show(&json!([]), false);
    look(engine.rebuild(now));
    engine.mirror.show(&json!([{ "id": "a", "calendars": [] }, { "id": "b", "calendars": [] }]), false);
    look(engine.rebuild(now));
    engine.mirror.snapshot(&json!({ "account": "a", "events": [meeting("a", "daily")] }));
    look(engine.rebuild(now));
    let both = json!([{ "id": "a", "calendars": ["c"] }, { "id": "b", "calendars": ["c"] }]);
    engine.mirror.show(&both, false);
    look(engine.rebuild(now));
    engine.mirror.snapshot(&json!({ "account": "b", "events": [] }));
    look(engine.rebuild(now));
    engine.mirror.show(&both, true);
    look(engine.rebuild(now));
    last
}

#[test]
fn a_call_kept_across_a_restart_is_still_a_call_once_the_data_is_back() {
    let dir = tempfile::tempdir().unwrap();
    let path = dir.path().join("isla/calendar/live.json");
    let mut before = restarted(&path, T);
    before.mirror.show(&json!([]), true);
    op(&mut before, json!({ "op": "joined", "event": "daily", "at": T }), T);
    let mut after = restarted(&path, T + 60_000);
    assert_eq!(start_over(&mut after).as_deref(), Some("call"));
    assert_eq!(after.act.joined, "daily");
    assert_eq!(restarted(&path, T + 60_000).act.joined, "daily");
}

#[test]
fn a_join_sent_before_the_data_is_back_holds() {
    let mut engine = Engine::new(Zone::named(chrono_tz::UTC));
    op(&mut engine, json!({ "op": "joined", "event": "daily", "at": T + 60_000 }), T + 60_000);
    assert_eq!(start_over(&mut engine).as_deref(), Some("call"));
}

#[test]
fn phases_run_while_an_account_never_delivers() {
    let mut engine = Engine::new(Zone::named(chrono_tz::UTC));
    engine.mirror.snapshot(&json!({ "account": "a", "events": [meeting("a", "daily")] }));
    engine.mirror.show(&json!([{ "id": "a", "calendars": ["c"] }, { "id": "b", "calendars": ["c"] }]), false);
    let at = |emits: &Emits| {
        let live = &emits.iter().rev().find(|(name, _)| *name == "live").unwrap().1;
        (live["meeting"]["phase"].as_str().map(str::to_owned), live["joinable"].as_str().map(str::to_owned))
    };
    let first = engine.rebuild(T - 20 * 60_000);
    assert_eq!(at(&first), (None, None));
    let waiting = engine.tick(T - 60_000);
    assert_eq!(at(&waiting), (Some("wait".into()), Some("a\nc\ndaily".into())));
    assert_eq!(phase(&engine.tick(T + 30_000)).as_deref(), Some("start"));
}

fn op(engine: &mut Engine, args: serde_json::Value, now: i64) {
    let mut args = args;
    args["cmd"] = json!("live");
    engine.act(&Req::parse(&args.to_string()).unwrap(), now).unwrap();
}

fn restarted(path: &std::path::Path, now: i64) -> Engine {
    let mut engine = Engine::new(Zone::named(chrono_tz::UTC));
    engine.keep_in(path.to_owned(), now);
    engine
}

#[test]
fn a_restart_keeps_dismissed_and_snoozed_meetings_until_they_age_out() {
    let dir = tempfile::tempdir().unwrap();
    let path = dir.path().join("isla/calendar/live.json");
    let now = 100 * DAY + 9 * 3_600_000;
    let mut engine = restarted(&path, now);
    engine.mirror.show(&json!([]), true);
    op(&mut engine, json!({ "op": "dismiss", "event": "daily" }), now);
    op(&mut engine, json!({ "op": "fold", "event": "sync", "until": now + 60_000 }), now);

    let back = restarted(&path, now + 3_600_000);
    assert!(back.act.done.contains_key("daily"));
    assert_eq!(back.act.collapsed, Some(("sync".to_owned(), now + 60_000)));
    assert!(restarted(&path, now + DAY).act.done.contains_key("daily"));
    assert!(restarted(&path, now + 2 * DAY).act.done.is_empty());
}
