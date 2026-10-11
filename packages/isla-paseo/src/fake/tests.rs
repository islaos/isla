//! Tests of the fake daemon over the packaged fixture, through the real
//! tracker: the prototype's timeline, jumps and the answers' follow-ups.

use serde_json::{Value, json};

use super::script::{Script, load_fixture};
use super::world::iso;
use crate::normalize::parse_iso;
use crate::tracker::{Out, Tracker};

const NOW: i64 = 1_791_699_683_005;

fn run(script: &mut Script, tracker: &mut Tracker, to: f64) -> Out {
    let mut out = Vec::new();
    for (at, message) in script.advance((to * 1000.0) as i64, NOW) {
        out.extend(tracker.handle(&message, at));
    }
    out
}

fn start() -> (Script, Tracker) {
    let script = Script::new(load_fixture().unwrap(), NOW - 60_000);
    let mut tracker = Tracker::default();
    tracker.handle(&script.world.snapshot(), NOW);
    (script, tracker)
}

fn find<'a>(out: &'a Out, name: &str, key: &str, id: &str) -> Option<&'a Value> {
    out.iter().find(|(n, v)| *n == name && v[key] == id).map(|(_, v)| v)
}

#[test]
fn iso_round_trips() {
    assert_eq!(iso(NOW), "2026-10-11T06:21:23.005Z");
    assert_eq!(parse_iso(&iso(951_868_799_999)), Some(951_868_799_999));
}

#[test]
fn the_timeline_plays_the_prototype() {
    let (mut script, mut tracker) = start();
    assert_eq!(tracker.agents().len(), 8, "r1 is hidden until spawned");
    let out = run(&mut script, &mut tracker, 6.0);
    let prompt = out.iter().find(|(n, _)| *n == "prompt").map(|(_, v)| v).unwrap();
    assert_eq!(prompt["prompt"]["detail"], "npx vitest run src/styles/theme.test.ts --bail=1");
    assert_eq!(prompt["fresh"], true);
    let out = run(&mut script, &mut tracker, 40.0);
    let s1 = find(&out, "finished", "agentId", "s1").unwrap();
    assert_eq!(s1["durationMs"], 3000, "ran from 9 s to 12 s of fake time");
    assert!(find(&out, "failed", "agentId", "c1").is_some());
    let spawned = out.iter().find(|(n, v)| *n == "agent" && v["agent"]["id"] == "r1").unwrap();
    assert_eq!(spawned.1["agent"]["parentId"], "o1");
    let waiting: Vec<_> = tracker.agents().into_iter().filter(|a| a["state"] == "waiting").collect();
    assert_eq!(waiting.len(), 2, "the permission and the question still wait");
}

#[test]
fn an_allowed_prompt_runs_then_finishes_and_a_denied_one_stops() {
    let (mut script, mut tracker) = start();
    run(&mut script, &mut tracker, 16.0);
    let args = json!({ "agentId": "a2", "requestId": "perm-a2", "actionId": "once" });
    let message = tracker.respond(args.as_object().unwrap()).unwrap();
    tracker.sent(&message);
    let mut out = Vec::new();
    for (at, m) in script.answer("perm-a2", &message["response"], NOW) {
        out.extend(tracker.handle(&m, at));
    }
    let resolved = find(&out, "resolved", "requestId", "perm-a2").unwrap();
    assert_eq!((resolved["outcome"].as_str(), resolved["by"].as_str()), (Some("allowed"), Some("isla")));
    let out = run(&mut script, &mut tracker, 21.0);
    assert!(find(&out, "finished", "agentId", "a2").is_some());

    let deny = json!({ "behavior": "deny" });
    for (at, m) in script.answer("ask-e1", &deny, NOW) {
        tracker.handle(&m, at);
    }
    run(&mut script, &mut tracker, 22.0);
    let e1 = tracker.agents().into_iter().find(|a| a["id"] == "e1").unwrap();
    assert_eq!(e1["state"], "idle");
}

#[test]
fn restart_goes_back_to_the_start() {
    let (mut script, mut tracker) = start();
    run(&mut script, &mut tracker, 30.0);
    script.restart(NOW);
    assert_eq!(script.clock, 0);
    let mut fresh = Tracker::default();
    fresh.handle(&script.world.snapshot(), NOW);
    assert!(fresh.agents().iter().all(|a| a["state"] != "waiting"));
}
