//! The agents' snapshots and updates: what is kept per agent and the
//! `agent`, `agents`, `removed` and `prompt` events they produce.

use serde_json::{Value, json};

use super::{Out, Tracker, pending_ids};
use crate::normalize::{self, ms_of, str_of};

impl Tracker {
    pub(super) fn snapshot(&mut self, payload: &Value, now: i64) -> Out {
        self.agents.clear();
        let entries = payload.get("entries").and_then(Value::as_array).cloned().unwrap_or_default();
        for entry in entries {
            let raw = entry.get("agent").cloned().unwrap_or(Value::Null);
            let placement = entry.get("project").cloned().unwrap_or(Value::Null);
            self.store(raw, Some(placement), now);
        }
        self.synced = true;
        vec![("agents", json!({ "agents": self.agents() }))]
    }

    /// Keeps a snapshot, its placement when given, and its turn's start.
    fn store(&mut self, raw: Value, placement: Option<Value>, now: i64) -> Option<String> {
        let id = str_of(&raw, "id")?.to_owned();
        let entry = self.agents.entry(id.clone()).or_default();
        if let Some(p) = placement.filter(|p| !p.is_null()) {
            entry.placement = p;
        }
        if normalize::state_of(&raw) == "running" {
            let turn = raw.get("activeTurn").cloned().unwrap_or(Value::Null);
            entry.run_started = ms_of(&turn, "startedAt").as_i64().or(entry.run_started).or(Some(now));
        } else {
            entry.verb.clear();
        }
        for request in raw.get("pendingPermissions").and_then(Value::as_array).into_iter().flatten() {
            if let Some(rid) = str_of(request, "id") {
                self.known.insert(rid.to_owned(), request.clone());
            }
        }
        entry.raw = raw;
        Some(id)
    }

    pub(super) fn upsert(&mut self, raw: Value, placement: Option<Value>, now: i64) -> Out {
        let before = self.agents.get(str_of(&raw, "id").unwrap_or("")).map(|e| pending_ids(&e.raw));
        let Some(id) = self.store(raw, placement, now) else { return Vec::new() };
        let after = pending_ids(&self.agents[&id].raw);
        let mut out = Vec::new();
        for gone in before.iter().flatten().filter(|r| !after.contains(r)) {
            self.vanished.insert(gone.clone(), (id.clone(), now));
        }
        // Back in a later snapshot: still pending, not gone.
        self.vanished.retain(|request, _| !after.contains(request));
        out.extend(self.agent_out(&id));
        for new in after.iter().filter(|r| !before.iter().flatten().any(|b| b == *r)) {
            out.extend(self.prompt_out(&id, new));
        }
        out
    }

    fn prompt_out(&self, agent_id: &str, request_id: &str) -> Option<(&'static str, Value)> {
        let raw = &self.agents.get(agent_id)?.raw;
        let request = raw
            .get("pendingPermissions")?
            .as_array()?
            .iter()
            .find(|r| str_of(r, "id") == Some(request_id))?;
        let prompt = normalize::prompt::prompt(agent_id, request);
        Some(("prompt", json!({ "prompt": prompt, "fresh": self.synced })))
    }

    pub(super) fn remove(&mut self, id: &str) -> Out {
        if self.agents.remove(id).is_none() {
            return Vec::new();
        }
        vec![("removed", json!({ "id": id }))]
    }

    /// A request event: added to its agent's pending list unless there.
    pub(super) fn requested(&mut self, payload: &Value, now: i64) -> Out {
        let agent_id = str_of(payload, "agentId").unwrap_or("");
        let request = payload.get("request").cloned().unwrap_or(Value::Null);
        let Some(entry) = self.agents.get(agent_id) else { return Vec::new() };
        let mut raw = entry.raw.clone();
        let list = raw.get_mut("pendingPermissions").and_then(Value::as_array_mut);
        match list {
            Some(list) if list.iter().any(|r| r.get("id") == request.get("id")) => return Vec::new(),
            Some(list) => list.push(request),
            None => raw["pendingPermissions"] = json!([request]),
        }
        self.upsert(raw, None, now)
    }
}
