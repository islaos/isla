//! Real mode: the Paseo daemon over its WebSocket. Finds it through
//! `paseo.pid`, keeps one connection (session.rs), reconnects after
//! 1, 2, 4, 8 and then every 15 s, and reports each state change as a
//! `status` event (PROTOCOL.md).

mod endpoint;
mod session;
mod socket;

#[cfg(test)]
mod tests;

use std::sync::mpsc::{Receiver, RecvTimeoutError};
use std::time::{Duration, Instant};

use serde_json::{Value, json};

use crate::proto::Req;
use crate::tracker::Tracker;
use session::{Refused, Session};

fn status(state: &str, server_id: &str, message: &str) {
    crate::proto::event("status", json!({ "state": state, "serverId": server_id, "message": message }));
}

fn backoff(attempt: u32) -> Duration {
    Duration::from_secs([1, 2, 4, 8, 15][attempt.min(4) as usize])
}

/// `respond` refuses with `readOnly` under `ISLA_PASEO_READONLY=1`, for
/// checks against a daemon whose agents are real.
fn read_only() -> bool {
    std::env::var("ISLA_PASEO_READONLY").is_ok_and(|v| v == "1")
}

/// A request while connected.
fn serve(session: &mut Session, req: Req) {
    match req.cmd.as_str() {
        "state" => {
            let agents = session.tracker().agents();
            let server = session.server_id.clone();
            req.ok(json!({ "state": "online", "serverId": server, "agents": agents }));
        }
        "respond" if read_only() => req.fail("readOnly", "ISLA_PASEO_READONLY is set"),
        "respond" => match session.tracker().respond(&req.args) {
            Ok(message) => match session.deliver(message.clone()) {
                Ok(()) => {
                    session.tracker().sent(&message);
                    req.ok(json!({}))
                }
                Err(error) => req.fail("offline", format!("{error:#}")),
            },
            Err(error) => req.finish(Err(error)),
        },
        other => {
            let other = other.to_owned();
            req.fail("invalid", format!("unknown command `{other}`"))
        }
    }
}

/// A request while not connected: `state` answers, the rest are offline.
fn serve_offline(state: &str, server_id: &str, req: Req) {
    match req.cmd.as_str() {
        "state" => {
            req.ok(json!({ "state": state, "serverId": server_id, "agents": Value::Array(Vec::new()) }))
        }
        "respond" => req.fail("offline", "not connected to the Paseo daemon"),
        other => {
            let other = other.to_owned();
            req.fail("invalid", format!("unknown command `{other}`"))
        }
    }
}

/// Waits `wait`, answering requests meanwhile.
fn pause(requests: &Receiver<Req>, wait: Duration, state: &str, server_id: &str) {
    let until = Instant::now() + wait;
    while let Some(left) = until.checked_duration_since(Instant::now()) {
        match requests.recv_timeout(left) {
            Ok(req) => serve_offline(state, server_id, req),
            Err(RecvTimeoutError::Timeout) => return,
            Err(RecvTimeoutError::Disconnected) => std::process::exit(0),
        }
    }
}

pub fn run(requests: Receiver<Req>) {
    let mut tracker = Tracker::default();
    let mut attempt = 0u32;
    let mut last = String::new();
    loop {
        let found = endpoint::discover();
        let server_id = found.as_ref().map(|e| e.server_id.clone()).unwrap_or_default();
        let (state, message) = match found {
            Err(error) => ("offline", format!("{error:#}")),
            Ok(endpoint) => match Session::open(&endpoint, &mut tracker) {
                Ok(mut session) => {
                    attempt = 0;
                    status("online", &session.server_id, "");
                    let ended = session.run(&requests, serve);
                    ("offline", ended.err().map(|e| format!("{e:#}")).unwrap_or_default())
                }
                Err(Refused::Denied(reason)) => ("denied", reason),
                Err(Refused::Incompatible) => ("incompatible", String::new()),
                Err(Refused::Failed(error)) => ("offline", format!("{error:#}")),
            },
        };
        if state != last || attempt == 0 {
            eprintln!("isla-paseo: {state}: {message}");
            status(state, &server_id, &message);
            if !tracker.agents().is_empty() {
                tracker.reset();
                crate::proto::event("agents", json!({ "agents": [] }));
            }
        }
        last = state.to_owned();
        pause(&requests, backoff(attempt), state, &server_id);
        attempt += 1;
    }
}
