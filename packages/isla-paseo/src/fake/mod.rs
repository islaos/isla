//! Fake mode (PROTOCOL.md, "Fake mode"): `ISLA_PASEO_FAKE=1` replaces the
//! daemon with a scripted one (script.rs, world.rs) speaking the same
//! session messages into the same tracker, so the island sees exactly
//! what real mode would send. The fake-only requests stage scenes:
//! fakeAt, fakePause, fakeOffline, fakeResolve, fakeReset.

mod script;
mod serve;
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
