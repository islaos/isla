//! Tests of the tracker: shared builders for the snapshots and messages.

use serde_json::{Map, Value, json};

use super::{Out, Tracker};

mod prompts;
mod resolutions;

pub fn shell() -> Value {
    json!({
        "id": "p1", "kind": "tool", "name": "shell", "detail": { "type": "shell", "command": "ls" },
        "actions": [
            { "id": "deny", "label": "Deny", "behavior": "deny" },
            { "id": "always", "label": "Always allow", "behavior": "allow" },
            { "id": "once", "label": "Allow once", "behavior": "allow" },
        ],
    })
}

pub fn question() -> Value {
    json!({ "id": "q1", "kind": "question", "input": { "toolUse": "x", "questions": [
        { "question": "Escape closes?", "header": "Escape", "options": [{ "label": "Close" }] },
    ]}})
}

pub fn agent(id: &str, status: &str, pending: Vec<Value>) -> Value {
    json!({
        "id": id, "provider": "codex", "cwd": "/w", "model": null, "status": status, "title": id,
        "activeTurn": { "turnId": "t", "startedAt": "2000-03-01T00:00:00Z" },
        "pendingPermissions": pending, "labels": {},
    })
}

pub fn message(kind: &str, payload: Value) -> Value {
    json!({ "type": kind, "payload": payload })
}

pub fn snapshot(agents: Vec<Value>) -> Value {
    let entries: Vec<Value> = agents.into_iter().map(|a| json!({ "agent": a, "project": null })).collect();
    message("fetch_agents_response", json!({ "entries": entries }))
}

pub fn named<'a>(out: &'a Out, name: &str) -> Vec<&'a Value> {
    out.iter().filter(|(n, _)| *n == name).map(|(_, v)| v).collect()
}

pub fn args(value: Value) -> Map<String, Value> {
    value.as_object().unwrap().clone()
}
