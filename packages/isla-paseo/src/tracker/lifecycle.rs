//! Late resolutions and the turn lifecycle: `resolved` for vanished
//! prompts, `finished` and `failed` on attention, and verbs from streams.

use serde_json::{Value, json};

use super::{Out, Tracker, VANISH_MS};
use crate::normalize::{self, str_of};

impl Tracker {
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

    pub(super) fn attention(&mut self, payload: &Value, now: i64) -> Out {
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

    pub(super) fn stream(&mut self, payload: &Value) -> Out {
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
