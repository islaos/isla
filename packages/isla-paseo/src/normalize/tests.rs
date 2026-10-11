//! Tests of the normalization: times, state buckets, prompts and verbs.

use serde_json::json;

use super::prompt::prompt;
use super::verb::verb;
use super::{agent, parse_iso, state_of};

#[test]
fn iso_times_parse_to_unix_ms() {
    assert_eq!(parse_iso("2000-03-01T00:00:00Z"), Some(951_868_800_000));
    assert_eq!(parse_iso("2026-10-11T06:21:23.005Z"), Some(1_791_699_683_005));
    assert_eq!(parse_iso("2026-10-11T06:21:23.5Z"), Some(1_791_699_683_500));
    assert_eq!(parse_iso("yesterday"), None);
}

#[test]
fn buckets_follow_the_daemon_priority() {
    let waiting = json!({ "status": "running", "pendingPermissions": [{ "id": "p" }] });
    assert_eq!(state_of(&waiting), "waiting");
    assert_eq!(state_of(&json!({ "status": "idle", "attentionReason": "permission" })), "waiting");
    assert_eq!(state_of(&json!({ "status": "error" })), "failed");
    assert_eq!(
        state_of(&json!({ "status": "idle", "attentionReason": "error", "requiresAttention": true })),
        "failed"
    );
    assert_eq!(state_of(&json!({ "status": "initializing" })), "running");
    assert_eq!(state_of(&json!({ "status": "idle", "requiresAttention": true })), "done");
    assert_eq!(state_of(&json!({ "status": "idle", "requiresAttention": false })), "idle");
}

#[test]
fn agent_reads_placement_parent_and_turn() {
    let raw = json!({
        "id": "a", "provider": "codex", "cwd": "/w/redesign", "model": "GPT-5.4", "title": null,
        "status": "running", "activeTurn": { "turnId": "t", "startedAt": "2000-03-01T00:00:00Z" },
        "pendingPermissions": [], "labels": { "paseo.parent-agent-id": "o1" },
    });
    let a = agent(&raw, &json!({ "projectName": "Paseo", "workspaceName": null }), "Thinking");
    assert_eq!(a["title"], "New agent");
    assert_eq!(a["providerLabel"], "Codex");
    assert_eq!(a["project"], "Paseo");
    assert_eq!(a["workspace"], "redesign", "falls back to the cwd's folder");
    assert_eq!(a["parentId"], "o1");
    assert_eq!(a["startedAt"], 951_868_800_000_i64);
    assert_eq!(a["state"], "running");
}

#[test]
fn shell_request_is_a_command_with_the_providers_actions() {
    let request = json!({
        "id": "r", "kind": "tool", "name": "shell", "description": "Run the tests",
        "detail": { "type": "shell", "command": "npx vitest run" },
        "actions": [{ "id": "deny", "label": "Deny", "behavior": "deny" }, { "id": "once", "label": "Allow once", "behavior": "allow", "variant": "primary" }],
    });
    let p = prompt("a", &request);
    assert_eq!(p["kind"], "command");
    assert_eq!(p["detail"], "npx vitest run");
    assert_eq!(p["reason"], "Run the tests");
    assert_eq!(p["actions"][1]["label"], "Allow once");
    assert_eq!(p["actions"][0]["variant"], "secondary", "a missing variant is secondary");
}

#[test]
fn default_actions_match_the_app() {
    let plan = prompt("a", &json!({ "id": "r", "kind": "plan", "metadata": { "planText": "1. Do it" } }));
    assert_eq!(plan["plan"], "1. Do it");
    assert_eq!(plan["actions"][0]["id"], "reject");
    assert_eq!(plan["actions"][1]["label"], "Implement");
    let tool = prompt("a", &json!({ "id": "r", "kind": "tool", "title": "Use the browser" }));
    assert_eq!(tool["kind"], "tool");
    assert_eq!(tool["detail"], "Use the browser");
    assert_eq!(tool["actions"][1]["label"], "Allow");
}

#[test]
fn questions_keep_header_options_and_free_text() {
    let request = json!({ "id": "q", "kind": "question", "input": { "questions": [
        { "question": "Which?", "header": "Pick", "options": [{ "label": "A", "description": "first" }], "multiSelect": true },
        { "question": "Why?", "options": [] },
        { "header": "broken" },
    ]}});
    let p = prompt("a", &request);
    let qs = p["questions"].as_array().unwrap();
    assert_eq!(qs.len(), 2, "a question without text is skipped");
    assert_eq!(qs[0]["header"], "Pick");
    assert_eq!(qs[0]["multi"], true);
    assert_eq!(qs[0]["other"], false);
    assert_eq!(qs[1]["header"], "Why?", "the header falls back to the text");
    assert_eq!(qs[1]["other"], true, "no options means a typed answer");
    assert!(p["actions"].as_array().unwrap().is_empty());
}

#[test]
fn verbs_come_from_running_tool_calls() {
    let call = |detail: serde_json::Value, status: &str| json!({ "type": "tool_call", "status": status, "detail": detail });
    let edit = json!({ "type": "edit", "filePath": "src/styles/theme.ts" });
    assert_eq!(verb(&call(edit.clone(), "running")).as_deref(), Some("Editing theme.ts"));
    assert_eq!(verb(&call(edit, "completed")), None);
    let shell = json!({ "type": "shell", "command": "CI=1 /usr/bin/cargo test orders --release" });
    assert_eq!(verb(&call(shell, "running")).as_deref(), Some("Running cargo test orders"));
    let fetch = json!({ "type": "fetch", "url": "https://docs.rs/serde/latest" });
    assert_eq!(verb(&call(fetch, "running")).as_deref(), Some("Fetching docs.rs"));
    assert_eq!(verb(&json!({ "type": "reasoning", "text": "" })).as_deref(), Some("Thinking"));
    assert_eq!(verb(&json!({ "type": "user_message", "text": "hi" })), None);
}
