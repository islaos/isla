//! Fake mode (PROTOCOL.md, "Fake mode"): answers every request from a
//! fixture, with no D-Bus and no network; acts and sends change its
//! in-memory state, and `fakeArrive` goes through the notification rules.

mod controls;
mod fixture;
mod query;
mod reads;
mod state;
mod writes;

use std::sync::{LazyLock, Mutex};
use std::time::Duration;

use serde_json::Value;

use crate::proto::{self, Handled, Req};
use state::State;

/// A handler's answer: the result, a `part` sent ahead of it (the list's
/// "cached" first page while a delay is set) and events sent after it.
pub struct Out {
    pub result: Value,
    pub part: Option<Value>,
    pub events: Vec<(&'static str, Value)>,
}

impl Out {
    pub fn new(result: Value) -> Out {
        Out { result, part: None, events: Vec::new() }
    }

    pub fn event(mut self, name: &'static str, fields: Value) -> Out {
        self.events.push((name, fields));
        self
    }
}

type Reply = anyhow::Result<Out>;
type Handler = fn(&mut State, &Req) -> Reply;

const HANDLERS: &[(&str, Handler)] = &[
    ("accounts", reads::accounts),
    ("openPanel", reads::open_panel),
    ("boxes", reads::boxes),
    ("list", reads::list),
    ("thread", reads::thread),
    ("contacts", reads::contacts),
    ("refresh", reads::refresh),
    ("act", writes::act),
    ("send", writes::send),
    ("attachment", writes::attachment),
    ("notify", controls::notify),
    ("fakeArrive", controls::fake_arrive),
    ("fakeState", controls::fake_state),
    ("fakeDelay", controls::fake_delay),
];

static STATE: LazyLock<Mutex<State>> = LazyLock::new(|| Mutex::new(load()));

pub fn enabled() -> bool {
    std::env::var("ISLA_MAIL_FAKE").is_ok_and(|v| v == "1")
}

/// Loads the fixture now, so the first request does not wait for it.
pub fn start() {
    LazyLock::force(&STATE);
}

/// The fixture (`ISLA_MAIL_FIXTURE`, else the source tree's); an empty
/// world when it cannot be read.
fn load() -> State {
    let path = std::env::var("ISLA_MAIL_FIXTURE")
        .unwrap_or_else(|_| concat!(env!("CARGO_MANIFEST_DIR"), "/fixtures/mock.json").to_owned());
    match fixture::load(&path, crate::now_ms()) {
        Ok(state) => state,
        Err(error) => {
            eprintln!("isla-mail (fake): {error:#}");
            State::default()
        }
    }
}

/// Takes every request: unknown commands fail with `invalid`.
pub fn handle(req: Req) -> Handled {
    let Some((_, handler)) = HANDLERS.iter().find(|(cmd, _)| *cmd == req.cmd) else {
        let cmd = req.cmd.clone();
        req.fail("invalid", format!("unknown command `{cmd}`"));
        return Ok(());
    };
    let (reply, delay) = {
        let mut s = STATE.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
        (handler(&mut s, &req), s.delay_ms)
    };
    if let Ok(Out { part: Some(part), .. }) = &reply {
        req.part(part.clone());
    }
    if delay == 0 {
        deliver(req, reply);
    } else {
        std::thread::spawn(move || {
            std::thread::sleep(Duration::from_millis(delay));
            deliver(req, reply);
        });
    }
    Ok(())
}

/// The reply, then its events.
fn deliver(req: Req, reply: Reply) {
    match reply {
        Ok(out) => {
            req.ok(out.result);
            for (name, fields) in out.events {
                proto::event(name, fields);
            }
        }
        Err(error) => req.finish(Err(error)),
    }
}

#[cfg(test)]
mod tests;
