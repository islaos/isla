//! Tests of the tracker: prompts appearing and resolving, who answered,
//! the responses it builds, late resolutions and durations.

use serde_json::{Map, Value, json};

use super::{Out, Tracker};

fn shell() -> Value {
    json!({
        "id": "p1", "kind": "tool", "name": "shell", "detail": { "type": "shell", "command": "ls" },
        "actions": [
            { "id": "deny", "label": "Deny", "behavior": "deny" },
            { "id": "always", "label": "Always allow", "behavior": "allow" },
            { "id": "once", "label": "Allow once", "behavior": "allow" },
        ],
    })
}

fn question() -> Value {
    json!({ "id": "q1", "kind": "question", "input": { "toolUse": "x", "questions": [
        { "question": "Escape closes?", "header": "Escape", "options": [{ "label": "Close" }] },
    ]}})
}

fn agent(id: &str, status: &str, pending: Vec<Value>) -> Value {
    json!({
        "id": id, "provider": "codex", "cwd": "/w", "model": null, "status": status, "title": id,
        "activeTurn": { "turnId": "t", "startedAt": "2000-03-01T00:00:00Z" },
        "pendingPermissions": pending, "labels": {},
    })
}

fn message(kind: &str, payload: Value) -> Value {
    json!({ "type": kind, "payload": payload })
}

fn snapshot(agents: Vec<Value>) -> Value {
    let entries: Vec<Value> = agents.into_iter().map(|a| json!({ "agent": a, "project": null })).collect();
    message("fetch_agents_response", json!({ "entries": entries }))
}

fn named<'a>(out: &'a Out, name: &str) -> Vec<&'a Value> {
    out.iter().filter(|(n, _)| *n == name).map(|(_, v)| v).collect()
}

fn args(value: Value) -> Map<String, Value> {
    value.as_object().unwrap().clone()
}

#[test]
fn prompts_pending_at_connect_are_not_fresh_and_later_ones_are() {
    let mut t = Tracker::default();
    let out = t.handle(&snapshot(vec![agent("a", "running", vec![shell()])]), 0);
    assert_eq!(named(&out, "agents")[0]["agents"][0]["state"], "waiting");
    assert!(named(&out, "prompt").is_empty(), "the snapshot carries them in the agents");
    let out =
        t.handle(&message("agent_permission_request", json!({ "agentId": "a", "request": question() })), 0);
    let prompts = named(&out, "prompt");
    assert_eq!(prompts.len(), 1);
    assert_eq!(prompts[0]["fresh"], true);
    assert_eq!(prompts[0]["prompt"]["kind"], "question");
    let again =
        t.handle(&message("agent_permission_request", json!({ "agentId": "a", "request": question() })), 0);
    assert!(again.is_empty(), "a request already pending is not announced twice");
}

#[test]
fn answers_are_keyed_by_header_and_keep_the_input() {
    let mut t = Tracker::default();
    t.handle(&snapshot(vec![agent("a", "idle", vec![question()])]), 0);
    let msg = t
        .respond(&args(json!({ "agentId": "a", "requestId": "q1", "answers": { "Escape": "Close" } })))
        .unwrap();
    assert_eq!(msg["type"], "agent_permission_response");
    assert_eq!(msg["response"]["behavior"], "allow");
    assert_eq!(msg["response"]["updatedInput"]["answers"]["Escape"], "Close");
    assert_eq!(msg["response"]["updatedInput"]["toolUse"], "x");
    let dismiss = t.respond(&args(json!({ "agentId": "a", "requestId": "q1", "dismiss": true }))).unwrap();
    assert_eq!(dismiss["response"], json!({ "behavior": "deny", "message": "Dismissed by user" }));
}

#[test]
fn actions_map_to_allow_or_deny() {
    let mut t = Tracker::default();
    t.handle(&snapshot(vec![agent("a", "running", vec![shell()])]), 0);
    let deny = t.respond(&args(json!({ "agentId": "a", "requestId": "p1", "actionId": "deny" }))).unwrap();
    assert_eq!(
        deny["response"],
        json!({ "behavior": "deny", "selectedActionId": "deny", "message": "Denied by user" })
    );
    let once = t.respond(&args(json!({ "agentId": "a", "requestId": "p1", "actionId": "once" }))).unwrap();
    assert_eq!(once["response"], json!({ "behavior": "allow", "selectedActionId": "once" }));
    let bad = t.respond(&args(json!({ "agentId": "a", "requestId": "p1", "actionId": "nope" })));
    assert!(bad.is_err());
    let gone =
        t.respond(&args(json!({ "agentId": "a", "requestId": "zz", "actionId": "once" }))).unwrap_err();
    assert_eq!(gone.downcast_ref::<crate::proto::Failure>().unwrap().code, "notFound");
}

#[test]
fn resolutions_say_who_answered_and_how() {
    let mut t = Tracker::default();
    t.handle(&snapshot(vec![agent("a", "running", vec![shell()]), agent("b", "idle", vec![question()])]), 0);
    // An answer built but never sent leaves the resolution to Paseo.
    t.respond(&args(json!({ "agentId": "b", "requestId": "q1", "dismiss": true }))).unwrap();
    let msg = t.respond(&args(json!({ "agentId": "a", "requestId": "p1", "actionId": "always" }))).unwrap();
    t.sent(&msg);
    let resolution = json!({ "behavior": "allow", "selectedActionId": "always" });
    let out = t.handle(
        &message(
            "agent_permission_resolved",
            json!({ "agentId": "a", "requestId": "p1", "resolution": resolution }),
        ),
        0,
    );
    let r = named(&out, "resolved");
    assert_eq!((r[0]["outcome"].as_str(), r[0]["by"].as_str()), (Some("always"), Some("isla")));
    assert_eq!(named(&out, "agent")[0]["agent"]["state"], "running", "no longer waiting");
    let paseo = json!({ "behavior": "allow", "updatedInput": {} });
    let out = t.handle(
        &message(
            "agent_permission_resolved",
            json!({ "agentId": "b", "requestId": "q1", "resolution": paseo }),
        ),
        0,
    );
    let r = named(&out, "resolved");
    assert_eq!((r[0]["outcome"].as_str(), r[0]["by"].as_str()), (Some("answered"), Some("paseo")));
}

#[test]
fn a_prompt_gone_from_a_snapshot_waits_for_its_resolution() {
    let mut t = Tracker::default();
    t.handle(&snapshot(vec![agent("a", "running", vec![shell()])]), 0);
    let update = message("agent_update", json!({ "kind": "upsert", "agent": agent("a", "running", vec![]) }));
    assert!(named(&t.handle(&update, 1000), "resolved").is_empty());
    let resolution = json!({ "behavior": "deny" });
    let out = t.handle(
        &message(
            "agent_permission_resolved",
            json!({ "agentId": "a", "requestId": "p1", "resolution": resolution }),
        ),
        1200,
    );
    assert_eq!(
        named(&out, "resolved")[0]["outcome"],
        "denied",
        "the late resolution still knows the request"
    );
    assert!(t.tick(9000).is_empty(), "and nothing is reported twice");

    t.handle(&update, 0);
    t.handle(&message("agent_permission_request", json!({ "agentId": "a", "request": shell() })), 10_000);
    t.handle(&update, 10_000);
    assert!(t.tick(11_000).is_empty());
    let out = t.tick(11_500);
    assert_eq!(named(&out, "resolved")[0]["outcome"], "gone");
}

#[test]
fn finished_reports_the_turn_duration() {
    let mut t = Tracker::default();
    t.handle(&snapshot(vec![agent("a", "running", vec![])]), 0);
    let started = 951_868_800_000_i64;
    let payload = json!({ "agentId": "a", "reason": "finished", "timestamp": "", "shouldNotify": false });
    let out = t.handle(&message("agent_attention_required", payload), started + 134_000);
    assert_eq!(named(&out, "finished")[0]["durationMs"], 134_000);
    assert_eq!(
        t.handle(&message("agent_update", json!({ "kind": "remove", "agentId": "a" })), 0)[0].0,
        "removed"
    );
}

#[test]
fn a_prompt_back_in_a_later_snapshot_is_not_gone() {
    let mut t = Tracker::default();
    t.handle(&snapshot(vec![agent("a", "running", vec![shell()])]), 0);
    let without =
        message("agent_update", json!({ "kind": "upsert", "agent": agent("a", "running", vec![]) }));
    let with =
        message("agent_update", json!({ "kind": "upsert", "agent": agent("a", "running", vec![shell()]) }));
    t.handle(&without, 1000);
    t.handle(&with, 1200);
    assert!(t.tick(5000).is_empty(), "still pending, so never reported gone");
}
