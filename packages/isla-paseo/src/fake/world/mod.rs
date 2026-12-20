//! The fake daemon's agents, kept as the daemon's own snapshots, and the
//! moves the script makes on them, each answered with the session
//! messages the real daemon would send (`agent_update`, `agent_stream`,
//! `agent_permission_request`, `agent_permission_resolved`,
//! `agent_attention_required`).

use std::collections::BTreeMap;

use serde_json::{Value, json};

use crate::normalize::str_of;

mod agent;

pub use agent::{Agent, agent_from, iso};

#[derive(Default)]
pub struct World {
    pub agents: BTreeMap<String, Agent>,
    calls: u64,
}

fn session(kind: &str, payload: Value) -> Value {
    json!({ "type": kind, "payload": payload })
}

impl World {
    /// The `fetch_agents_response` a subscriber gets first.
    pub fn snapshot(&self) -> Value {
        let entries: Vec<Value> = self
            .agents
            .values()
            .filter(|a| !a.hidden)
            .map(|a| json!({ "agent": a.raw, "project": a.placement }))
            .collect();
        let page = json!({ "nextCursor": null, "prevCursor": null, "hasMore": false });
        session("fetch_agents_response", json!({ "requestId": "fake", "entries": entries, "pageInfo": page }))
    }

    fn update(&self, id: &str) -> Vec<Value> {
        let Some(a) = self.agents.get(id).filter(|a| !a.hidden) else { return Vec::new() };
        vec![session("agent_update", json!({ "kind": "upsert", "agent": a.raw, "project": a.placement }))]
    }

    fn attention(id: &str, reason: &str, now: i64) -> Value {
        let payload =
            json!({ "agentId": id, "reason": reason, "timestamp": iso(now), "shouldNotify": false });
        session("agent_attention_required", payload)
    }

    /// Sets snapshot fields on one agent; false when it does not exist.
    fn set(&mut self, id: &str, fields: Value, now: i64) -> bool {
        let Some(agent) = self.agents.get_mut(id) else { return false };
        if let (Some(raw), Some(fields)) = (agent.raw.as_object_mut(), fields.as_object()) {
            raw.extend(fields.clone());
            raw.insert("updatedAt".into(), json!(iso(now)));
        }
        true
    }

    pub fn spawn(&mut self, id: &str) -> Vec<Value> {
        if let Some(a) = self.agents.get_mut(id) {
            a.hidden = false;
        }
        self.update(id)
    }

    pub fn run(&mut self, id: &str, now: i64) -> Vec<Value> {
        let turn = json!({ "turnId": format!("t{now}"), "startedAt": iso(now) });
        let fields = json!({ "status": "running", "activeTurn": turn, "requiresAttention": false, "attentionReason": null });
        if !self.set(id, fields, now) {
            return Vec::new();
        }
        self.update(id)
    }

    pub fn tool(&mut self, id: &str, detail: &Value, now: i64) -> Vec<Value> {
        self.calls += 1;
        let item = json!({
            "type": "tool_call", "callId": format!("c{}", self.calls), "name": str_of(detail, "type").unwrap_or("tool"),
            "detail": detail, "status": "running", "error": null,
        });
        let event = json!({ "type": "timeline", "item": item, "provider": "fake" });
        vec![session("agent_stream", json!({ "agentId": id, "event": event, "timestamp": iso(now) }))]
    }

    pub fn ask(&mut self, id: &str, request: &Value, now: i64) -> Vec<Value> {
        let Some(agent) = self.agents.get_mut(id) else { return Vec::new() };
        if let Some(list) = agent.raw["pendingPermissions"].as_array_mut() {
            list.push(request.clone());
        }
        self.set(id, json!({ "requiresAttention": true, "attentionReason": "permission" }), now);
        let mut out = vec![session("agent_permission_request", json!({ "agentId": id, "request": request }))];
        out.extend(self.update(id));
        out.push(Self::attention(id, "permission", now));
        out
    }

    /// The agent's turn ends: `finished`, or `error` with a message.
    pub fn end(&mut self, id: &str, error: Option<&str>, now: i64) -> Vec<Value> {
        let fields = match error {
            None => {
                json!({ "status": "idle", "activeTurn": null, "requiresAttention": true, "attentionReason": "finished" })
            }
            Some(e) => json!({ "status": "error", "activeTurn": null, "requiresAttention": true,
                               "attentionReason": "error", "lastError": e }),
        };
        if !self.set(id, fields, now) {
            return Vec::new();
        }
        let mut out = self.update(id);
        out.push(Self::attention(id, if error.is_some() { "error" } else { "finished" }, now));
        out
    }

    pub fn idle(&mut self, id: &str, now: i64) -> Vec<Value> {
        let fields = json!({ "status": "idle", "activeTurn": null, "requiresAttention": false, "attentionReason": null });
        if !self.set(id, fields, now) {
            return Vec::new();
        }
        self.update(id)
    }

    /// The request's agent, when it is pending.
    pub fn owner(&self, request_id: &str) -> Option<String> {
        self.agents.iter().find_map(|(id, a)| {
            let list = a.raw["pendingPermissions"].as_array()?;
            list.iter().any(|r| str_of(r, "id") == Some(request_id)).then(|| id.clone())
        })
    }

    /// A pending request answered with `resolution` (from the island or
    /// the Paseo window): resolved, then the agent's snapshot.
    pub fn resolve(&mut self, request_id: &str, resolution: &Value, now: i64) -> Vec<Value> {
        let Some(id) = self.owner(request_id) else { return Vec::new() };
        if let Some(list) = self.agents.get_mut(&id).and_then(|a| a.raw["pendingPermissions"].as_array_mut())
        {
            list.retain(|r| str_of(r, "id") != Some(request_id));
        }
        self.set(&id, json!({ "requiresAttention": false, "attentionReason": null }), now);
        let payload = json!({ "agentId": id, "requestId": request_id, "resolution": resolution });
        let mut out = vec![session("agent_permission_resolved", payload)];
        out.extend(self.update(&id));
        out
    }
}
