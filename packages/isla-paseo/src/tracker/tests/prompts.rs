//! Tests of prompts appearing and the responses the tracker builds.

use serde_json::json;

use super::*;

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
