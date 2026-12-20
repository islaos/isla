//! Fake mode's request handling: `state`, `respond` and the fake-only
//! requests that stage scenes.

use serde_json::{Value, json};

use super::Fake;
use crate::proto::Req;
use crate::tracker;

impl Fake {
    pub(super) fn serve(&mut self, req: Req) {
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
