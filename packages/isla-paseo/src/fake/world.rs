//! The fake daemon's agents, kept as the daemon's own snapshots, and the
//! moves the script makes on them, each answered with the session
//! messages the real daemon would send (`agent_update`, `agent_stream`,
//! `agent_permission_request`, `agent_permission_resolved`,
//! `agent_attention_required`).

use std::collections::BTreeMap;

use serde_json::{Value, json};

use crate::normalize::{PARENT_LABEL, str_of};

/// A fixture agent: its snapshot and its project placement.
#[derive(Clone)]
pub struct Agent {
    pub raw: Value,
    pub placement: Value,
    /// Hidden until a `spawn` step shows it.
    pub hidden: bool,
}

/// Unix ms as the daemon writes times (`toISOString`, UTC).
pub fn iso(ms: i64) -> String {
    let (days, rest) = (ms.div_euclid(86_400_000), ms.rem_euclid(86_400_000));
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = yoe + era * 400 + i64::from(m <= 2);
    let (h, mi, s, milli) = (rest / 3_600_000, rest / 60_000 % 60, rest / 1000 % 60, rest % 1000);
    format!("{y:04}-{m:02}-{d:02}T{h:02}:{mi:02}:{s:02}.{milli:03}Z")
}

/// A fixture entry (PROTOCOL.md, "Fake mode") as a daemon snapshot.
pub fn agent_from(def: &Value, now: i64) -> Agent {
    let running = str_of(def, "status") == Some("running");
    let since = def.get("since").and_then(Value::as_f64).unwrap_or(0.0);
    let started = now - (since * 1000.0) as i64;
    let mut labels = json!({});
    if let Some(parent) = str_of(def, "parent") {
        labels[PARENT_LABEL] = json!(parent);
    }
    let raw = json!({
        "id": str_of(def, "id").unwrap_or(""),
        "provider": str_of(def, "provider").unwrap_or("claude"),
        "cwd": format!("/home/demo/{}", str_of(def, "workspace").unwrap_or("main")),
        "model": str_of(def, "model").unwrap_or(""),
        "title": str_of(def, "title").unwrap_or("New agent"),
        "status": if running { "running" } else { "idle" },
        "activeTurn": if running { json!({ "turnId": "t0", "startedAt": iso(started) }) } else { Value::Null },
        "createdAt": iso(started),
        "updatedAt": iso(now),
        "pendingPermissions": [],
        "labels": labels,
        "requiresAttention": false,
        "attentionReason": null,
    });
    let placement = json!({
        "projectKey": str_of(def, "project").unwrap_or(""),
        "projectName": str_of(def, "project").unwrap_or(""),
        "workspaceName": str_of(def, "workspace").unwrap_or(""),
        "checkout": {},
    });
    Agent { raw, placement, hidden: def.get("hidden").and_then(Value::as_bool) == Some(true) }
}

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
