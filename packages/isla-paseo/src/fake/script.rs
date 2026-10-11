//! The fixture's timeline (PROTOCOL.md, "Fake mode"): steps at fake
//! seconds since start, run in order as the fake clock passes them, and
//! the follow-ups an answer schedules (allowed: the agent runs a command
//! and finishes; denied: it stops).

use anyhow::{Context, Result};
use serde_json::{Value, json};

use super::world::{World, agent_from};
use crate::normalize::str_of;

/// The packaged fixture, unless `ISLA_PASEO_FIXTURE` names another.
fn fixture_path() -> String {
    std::env::var("ISLA_PASEO_FIXTURE")
        .unwrap_or_else(|_| concat!(env!("CARGO_MANIFEST_DIR"), "/fixtures/agents.json").to_owned())
}

pub fn load_fixture() -> Result<Value> {
    let path = fixture_path();
    let text = std::fs::read_to_string(&path).with_context(|| format!("read {path}"))?;
    serde_json::from_str(&text).with_context(|| format!("parse {path}"))
}

pub struct Script {
    fixture: Value,
    pub world: World,
    steps: Vec<Value>,
    /// Steps run so far.
    done: usize,
    /// Follow-ups: (fake ms, step).
    later: Vec<(i64, Value)>,
    /// Fake ms since start.
    pub clock: i64,
}

fn at_ms(step: &Value) -> i64 {
    (step.get("at").and_then(Value::as_f64).unwrap_or(0.0) * 1000.0) as i64
}

impl Script {
    pub fn new(fixture: Value, now: i64) -> Script {
        let mut world = World::default();
        for def in fixture.get("agents").and_then(Value::as_array).into_iter().flatten() {
            let agent = agent_from(def, now);
            world.agents.insert(str_of(def, "id").unwrap_or("").to_owned(), agent);
        }
        let mut steps = fixture.get("timeline").and_then(Value::as_array).cloned().unwrap_or_default();
        steps.sort_by_key(at_ms);
        Script { fixture, world, steps, done: 0, later: Vec::new(), clock: 0 }
    }

    pub fn server_id(&self) -> &str {
        str_of(&self.fixture, "serverId").unwrap_or("srv_fake")
    }

    /// Back to the start (fakeReset, or fakeAt to an earlier time).
    pub fn restart(&mut self, now: i64) {
        *self = Script::new(self.fixture.clone(), now);
    }

    /// Runs every step and follow-up due by fake time `to`, in order.
    /// Each message comes with its time: `now` less how far before `to`
    /// its step was due, so a jump leaves the right durations behind.
    pub fn advance(&mut self, to: i64, now: i64) -> Vec<(i64, Value)> {
        let mut out = Vec::new();
        loop {
            let step_at = self.steps.get(self.done).map(at_ms).filter(|&at| at <= to);
            let later = self
                .later
                .iter()
                .enumerate()
                .filter(|(_, (at, _))| *at <= to)
                .min_by_key(|(_, (at, _))| *at)
                .map(|(i, (at, _))| (i, *at));
            let (due, step) = match (step_at, later) {
                (None, None) => break,
                (Some(s), Some((i, l))) if l < s => (l, self.later.remove(i).1),
                (None, Some((i, l))) => (l, self.later.remove(i).1),
                (s, _) => {
                    self.done += 1;
                    (s.unwrap_or(to), self.steps[self.done - 1].clone())
                }
            };
            let stamp = now - (to - due).max(0);
            out.extend(self.apply(&step, stamp).into_iter().map(|m| (stamp, m)));
        }
        self.clock = self.clock.max(to);
        out
    }

    fn apply(&mut self, step: &Value, now: i64) -> Vec<Value> {
        let id = str_of(step, "agent").unwrap_or("");
        let none = Value::Null;
        match str_of(step, "do").unwrap_or("") {
            "run" => self.world.run(id, now),
            "tool" => self.world.tool(id, step.get("detail").unwrap_or(&none), now),
            "ask" => self.world.ask(id, step.get("request").unwrap_or(&none), now),
            "finish" => self.world.end(id, None, now),
            "fail" => self.world.end(id, Some(str_of(step, "error").unwrap_or("Failed")), now),
            "spawn" => self.world.spawn(id),
            "idle" => self.world.idle(id, now),
            other => {
                eprintln!("isla-paseo: unknown fake step `{other}`");
                Vec::new()
            }
        }
    }

    /// A request answered (by the island, or by `fakeResolve` as if in
    /// the Paseo window): resolved now, follow-ups scheduled.
    pub fn answer(&mut self, request_id: &str, response: &Value, now: i64) -> Vec<(i64, Value)> {
        let Some(agent) = self.world.owner(request_id) else { return Vec::new() };
        let out = self.world.resolve(request_id, response, now).into_iter().map(|m| (now, m)).collect();
        let at = self.clock;
        if str_of(response, "behavior") == Some("allow") {
            let detail = json!({ "type": "shell", "command": "npx vitest run --bail=1" });
            self.later.push((at + 600, json!({ "do": "run", "agent": agent })));
            self.later.push((at + 700, json!({ "do": "tool", "agent": agent, "detail": detail })));
            self.later.push((at + 4000, json!({ "do": "finish", "agent": agent })));
        } else {
            self.later.push((at + 400, json!({ "do": "idle", "agent": agent })));
        }
        out
    }
}
