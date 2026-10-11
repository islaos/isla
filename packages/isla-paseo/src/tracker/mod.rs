//! The helper's picture of the daemon: every agent with its placement and
//! live verb, fed the daemon's session messages (real mode from the
//! socket, fake mode from its script) and turning them into PROTOCOL.md
//! events: `agents`, `agent`, `removed`, `prompt`, `resolved`,
//! `finished`, `failed`.

mod respond;

#[cfg(test)]
mod tests;

use std::collections::{BTreeMap, HashMap};

use serde_json::{Value, json};

use crate::normalize::{self, ms_of, str_of};

/// The events one message produced, in order.
pub type Out = Vec<(&'static str, Value)>;

/// Unix ms now.
pub fn now() -> i64 {
    let since = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default();
    i64::try_from(since.as_millis()).unwrap_or(i64::MAX)
}

/// Writes the events to the island.
pub fn emit(out: Out) {
    for (name, fields) in out {
        crate::proto::event(name, fields);
    }
}

/// A prompt that left an agent's snapshot without its resolution yet:
/// reported as `gone` once this long passes with no resolution.
const VANISH_MS: i64 = 1500;

#[derive(Default)]
struct Entry {
    raw: Value,
    placement: Value,
    verb: String,
    /// The current (or last) turn's start, for `finished`'s duration.
    run_started: Option<i64>,
}

#[derive(Default)]
pub struct Tracker {
    agents: BTreeMap<String, Entry>,
    /// Requests the island answered, with the outcome it chose.
    mine: HashMap<String, &'static str>,
    /// Requests gone from a snapshot: request id to (agent id, when).
    vanished: HashMap<String, (String, i64)>,
    /// The first snapshot arrived: prompts after it are `fresh`.
    synced: bool,
    /// Every request seen pending, kept until resolved, so a resolution
    /// arriving after its snapshot dropped it still knows its kind.
    known: HashMap<String, Value>,
}

fn pending_ids(raw: &Value) -> Vec<String> {
    raw.get("pendingPermissions")
        .and_then(Value::as_array)
        .map(|l| l.iter().filter_map(|r| str_of(r, "id").map(str::to_owned)).collect())
        .unwrap_or_default()
}

impl Tracker {
    /// A new connection: everything known is stale until its snapshot.
    pub fn reset(&mut self) {
        *self = Tracker { mine: std::mem::take(&mut self.mine), ..Tracker::default() };
    }

    pub fn agents(&self) -> Vec<Value> {
        self.agents.values().map(|e| normalize::agent(&e.raw, &e.placement, &e.verb)).collect()
    }

    fn agent_out(&self, id: &str) -> Option<(&'static str, Value)> {
        let e = self.agents.get(id)?;
        Some(("agent", json!({ "agent": normalize::agent(&e.raw, &e.placement, &e.verb) })))
    }

    /// The running agents, whose timelines give their verbs.
    pub fn running(&self) -> Vec<String> {
        self.agents
            .iter()
            .filter(|(_, e)| normalize::state_of(&e.raw) == "running")
            .map(|(id, _)| id.clone())
            .collect()
    }

    /// One session message (the `message` of a `session` frame).
    pub fn handle(&mut self, message: &Value, now: i64) -> Out {
        let payload = message.get("payload").cloned().unwrap_or(Value::Null);
        match str_of(message, "type").unwrap_or("") {
            "fetch_agents_response" => self.snapshot(&payload, now),
            "agent_update" if str_of(&payload, "kind") == Some("remove") => {
                self.remove(str_of(&payload, "agentId").unwrap_or(""))
            }
            "agent_update" => {
                let agent = payload.get("agent").cloned().unwrap_or(Value::Null);
                self.upsert(agent, payload.get("project").cloned(), now)
            }
            "agent_permission_request" => self.requested(&payload, now),
            "agent_permission_resolved" => self.resolved(&payload),
            "agent_attention_required" => self.attention(&payload, now),
            "agent_stream" => self.stream(&payload),
            _ => Vec::new(),
        }
    }

    fn snapshot(&mut self, payload: &Value, now: i64) -> Out {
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

    fn upsert(&mut self, raw: Value, placement: Option<Value>, now: i64) -> Out {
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

    fn remove(&mut self, id: &str) -> Out {
        if self.agents.remove(id).is_none() {
            return Vec::new();
        }
        vec![("removed", json!({ "id": id }))]
    }

    /// A request event: added to its agent's pending list unless there.
    fn requested(&mut self, payload: &Value, now: i64) -> Out {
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

    /// Prompts gone from snapshots whose resolution never came: `gone`.
    pub fn tick(&mut self, now: i64) -> Out {
        let late: Vec<String> = self
            .vanished
            .iter()
            .filter(|(_, (_, at))| now - at >= VANISH_MS)
            .map(|(id, _)| id.clone())
            .collect();
        late.into_iter()
            .filter_map(|id| {
                let (agent, _) = self.vanished.remove(&id)?;
                self.known.remove(&id);
                let by = if self.mine.remove(&id).is_some() { "isla" } else { "paseo" };
                Some(("resolved", json!({ "agentId": agent, "requestId": id, "outcome": "gone", "by": by })))
            })
            .collect()
    }

    fn attention(&mut self, payload: &Value, now: i64) -> Out {
        let agent_id = str_of(payload, "agentId").unwrap_or("");
        let Some(entry) = self.agents.get_mut(agent_id) else { return Vec::new() };
        match str_of(payload, "reason") {
            Some("finished") => {
                let started = entry.run_started.take();
                let duration = started.map_or(Value::Null, |s| Value::from((now - s).max(0)));
                vec![("finished", json!({ "agentId": agent_id, "durationMs": duration }))]
            }
            Some("error") => {
                entry.run_started = None;
                let error = str_of(&entry.raw, "lastError").unwrap_or("").to_owned();
                vec![("failed", json!({ "agentId": agent_id, "error": error }))]
            }
            _ => Vec::new(),
        }
    }

    fn stream(&mut self, payload: &Value) -> Out {
        let agent_id = str_of(payload, "agentId").unwrap_or("");
        let event = payload.get("event").cloned().unwrap_or(Value::Null);
        if str_of(&event, "type") != Some("timeline") {
            return Vec::new();
        }
        let Some(verb) = event.get("item").and_then(normalize::verb::verb) else { return Vec::new() };
        let Some(entry) = self.agents.get_mut(agent_id) else { return Vec::new() };
        if entry.verb == verb || normalize::state_of(&entry.raw) != "running" {
            return Vec::new();
        }
        entry.verb = verb;
        self.agent_out(agent_id).into_iter().collect()
    }
}
