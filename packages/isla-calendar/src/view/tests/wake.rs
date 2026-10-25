//! The boundary thread's wait, and the machine after a jump of the clock
//! (a resume or a set clock): one look at the new time puts it right.

use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use serde_json::json;

use super::super::engine::Engine;
use super::super::time::wake::{Waker, Woke};
use super::super::time::zone::{MIN, Zone};

fn wall_ms() -> i64 {
    SystemTime::now().duration_since(UNIX_EPOCH).unwrap().as_millis() as i64
}

#[test]
fn the_wait_ends_at_its_wall_deadline_or_when_rung() {
    let waker = Waker::new().unwrap();
    let begun = Instant::now();
    assert_eq!(waker.wait_until(wall_ms() + 40), Woke::Time);
    assert!(begun.elapsed() >= Duration::from_millis(35));
    assert_eq!(waker.wait_until(wall_ms() - 1000), Woke::Time);
    waker.ring();
    let begun = Instant::now();
    assert_eq!(waker.wait_until(wall_ms() + 60_000), Woke::Bell);
    assert!(begun.elapsed() < Duration::from_secs(1));
}

#[test]
fn after_a_jump_the_next_look_shows_the_meeting_of_the_new_time() {
    let t = 20_000 * 86_400_000 + 9 * 60 * MIN;
    let event = |id: &str, start: i64| {
        json!({ "id": id, "account": "a", "calendar": "c", "title": id, "start": start, "end": start + 30 * MIN,
                "meet": { "uri": "https://meet.google.com/x" }, "myResponse": "accepted" })
    };
    let mut engine = Engine::new(Zone::named(chrono_tz::UTC));
    engine
        .mirror
        .snapshot(&json!({ "account": "a", "events": [event("a", t + 5 * MIN), event("b", t + 60 * MIN)] }));
    engine.mirror.show(&json!([{ "id": "a", "calendars": ["c"] }]), true);
    let before = engine.rebuild(t);
    assert_eq!(before[1].1["meeting"]["event"], "a\nc\na");
    assert!(engine.deadline(t) <= t + 3 * MIN);
    // An hour later in one step, past several of A's boundaries.
    let later = t + 61 * MIN;
    let after = engine.tick(later);
    let live = after.iter().find(|(name, _)| *name == "live").unwrap();
    assert_eq!(
        (live.1["meeting"]["event"].as_str(), live.1["meeting"]["phase"].as_str()),
        (Some("a\nc\nb"), Some("start"))
    );
    assert!(engine.deadline(later) > later);
}
