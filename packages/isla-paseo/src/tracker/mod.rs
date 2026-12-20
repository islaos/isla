//! The helper's picture of the daemon: every agent with its placement and
//! live verb, fed the daemon's session messages (real mode from the
//! socket, fake mode from its script) and turning them into PROTOCOL.md
//! events: `agents`, `agent`, `removed`, `prompt`, `resolved`,
//! `finished`, `failed`.

mod agents;
mod lifecycle;
mod respond;

#[cfg(test)]
mod tests;

use std::collections::{BTreeMap, HashMap};

use serde_json::{Value, json};

use crate::normalize::{self, str_of};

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
}
