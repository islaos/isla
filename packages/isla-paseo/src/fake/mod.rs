//! Fake mode (PROTOCOL.md, "Fake mode"): `ISLA_PASEO_FAKE=1` replaces the
//! daemon with a scripted one (script.rs, world.rs) speaking the same
//! session messages into the same tracker, so the island sees exactly
//! what real mode would send. The fake-only requests stage scenes:
//! fakeAt, fakePause, fakeOffline, fakeResolve, fakeReset.

mod script;
mod world;

#[cfg(test)]
mod tests;

use std::sync::mpsc::{Receiver, RecvTimeoutError};
use std::time::{Duration, Instant};

use serde_json::{Value, json};

use crate::proto::Req;
use crate::tracker::{self, Tracker};
use script::Script;

pub fn enabled() -> bool {
    std::env::var("ISLA_PASEO_FAKE").is_ok_and(|v| v == "1")
}

struct Fake {
    script: Script,
    tracker: Tracker,
    paused: bool,
    offline: bool,
    tick: Instant,
}

impl Fake {
    fn status(&self) {
        let state = if self.offline { "offline" } else { "online" };
        crate::proto::event(
            "status",
            json!({ "state": state, "serverId": self.script.server_id(), "message": "" }),
        );
    }

    /// Connected: the status, then the snapshot, as after a real connect.
    fn connect(&mut self) {
        self.tracker.reset();
        self.status();
        let snapshot = self.script.world.snapshot();
        tracker::emit(self.tracker.handle(&snapshot, tracker::now()));
    }

    /// Daemon messages, each with its time, into the tracker (dropped
    /// while offline).
    fn feed(&mut self, messages: Vec<(i64, Value)>) {
        if self.offline {
            return;
        }
        for (at, message) in messages {
            tracker::emit(self.tracker.handle(&message, at));
        }
    }

    fn advance(&mut self) {
        let dt = i64::try_from(self.tick.elapsed().as_millis()).unwrap_or(0);
        self.tick = Instant::now();
        let now = tracker::now();
        if !self.paused {
            let to = self.script.clock + dt;
            let out = self.script.advance(to, now);
            self.feed(out);
        }
        if !self.offline {
            tracker::emit(self.tracker.tick(now));
        }
    }

    fn serve(&mut self, req: Req) {
        let now = tracker::now();
        match req.cmd.as_str() {
            "state" => {
                let state = if self.offline { "offline" } else { "online" };
                let agents = if self.offline { Vec::new() } else { self.tracker.agents() };
                req.ok(json!({ "state": state, "serverId": self.script.server_id(), "agents": agents }));
            }
            "respond" if self.offline => req.fail("offline", "fake daemon offline"),
            "respond" => match self.tracker.respond(&req.args) {
                Ok(message) => {
                    self.tracker.sent(&message);
                    let id = message["requestId"].as_str().unwrap_or("").to_owned();
                    let out = self.script.answer(&id, &message["response"], now);
                    req.ok(json!({}));
                    self.feed(out);
                }
                Err(error) => req.finish(Err(error)),
            },
            _ => self.control(req, now),
        }
    }

    fn control(&mut self, req: Req, now: i64) {
        match req.cmd.as_str() {
            "fakeAt" => {
                let to = (req.get("t").and_then(Value::as_f64).unwrap_or(0.0) * 1000.0) as i64;
                if to < self.script.clock {
                    self.script.restart(now);
                    self.connect();
                }
                let out = self.script.advance(to, now);
                req.ok(json!({ "t": to as f64 / 1000.0 }));
                self.feed(out);
            }
            "fakePause" => {
                self.paused = req.bool("on", true);
                req.ok(json!({ "t": self.script.clock as f64 / 1000.0 }));
            }
            "fakeOffline" => {
                self.offline = req.bool("on", true);
                req.ok(json!({}));
                if self.offline {
                    self.status();
                    self.tracker.reset();
                    crate::proto::event("agents", json!({ "agents": [] }));
                } else {
                    self.connect();
                }
            }
            "fakeResolve" => self.resolve(req, now),
            "fakeReset" => {
                self.script.restart(now);
                req.ok(json!({}));
                self.connect();
            }
            other => {
                let other = other.to_owned();
                req.fail("invalid", format!("unknown command `{other}`"))
            }
        }
    }

    /// A request answered in the "Paseo window": `behavior` allow or
    /// deny, optionally the action, or `answers` for a question.
    fn resolve(&mut self, req: Req, now: i64) {
        let id = req.get("requestId").and_then(Value::as_str).unwrap_or("").to_owned();
        if self.script.world.owner(&id).is_none() {
            return req.fail("notFound", format!("no pending request `{id}`"));
        }
        let mut response =
            json!({ "behavior": req.get("behavior").and_then(Value::as_str).unwrap_or("allow") });
        if let Some(action) = req.get("actionId") {
            response["selectedActionId"] = action.clone();
        }
        if let Some(answers) = req.get("answers") {
            response["updatedInput"] = json!({ "answers": answers });
        }
        let out = self.script.answer(&id, &response, now);
        req.ok(json!({}));
        self.feed(out);
    }
}

pub fn run(requests: Receiver<Req>) {
    let fixture = script::load_fixture().unwrap_or_else(|error| {
        eprintln!("isla-paseo: {error:#}");
        json!({})
    });
    let paused = std::env::var("ISLA_PASEO_FAKE_PAUSED").is_ok_and(|v| v == "1");
    let script = Script::new(fixture, tracker::now());
    let mut fake = Fake { script, tracker: Tracker::default(), paused, offline: false, tick: Instant::now() };
    fake.connect();
    loop {
        match requests.recv_timeout(Duration::from_millis(50)) {
            Ok(req) => fake.serve(req),
            Err(RecvTimeoutError::Timeout) => {}
            Err(RecvTimeoutError::Disconnected) => return,
        }
        fake.advance();
    }
}
