//! The polkit authentication agent: polkitd's `BeginAuthentication` becomes
//! a dialog on the island, the password goes from the island to polkit's own
//! helper, and the helper (never this agent) tells polkitd who
//! authenticated. PROTOCOL.md, "Polkit".
//!
//! Off unless `ISLA_POLKIT=1` (Isla's `modules.isla.polkit.enable`, on by
//! default): polkit takes one agent per session, which the host's may hold.

mod agent;
mod flow;
mod helper;
mod queue;
mod register;
mod retry;
mod subject;
#[cfg(test)]
mod tests;
mod words;

use serde_json::{Value, json};
use zbus::blocking::Connection;
use zeroize::Zeroizing;

use crate::proto::Req;
use queue::Input;

pub const POLKIT: &str = "org.freedesktop.PolicyKit1";
pub const AUTHORITY_PATH: &str = "/org/freedesktop/PolicyKit1/Authority";
pub const AUTHORITY: &str = "org.freedesktop.PolicyKit1.Authority";
pub const AGENT_PATH: &str = "/org/isla/polkit/agent";
/// The longest answer polkit's helper reads (its PAM_MAX_RESP_SIZE, 512,
/// with the newline).
const MAX_RESPONSE: usize = 511;

pub struct Polkit {
    conn: Connection,
}

/// Whether the agent is wanted: `ISLA_POLKIT=1`.
pub fn wanted() -> bool {
    std::env::var("ISLA_POLKIT").is_ok_and(|v| v == "1")
}

/// Serves the agent on the system bus and registers it with polkitd
/// whenever polkitd is there. None without a system bus.
pub fn start() -> Option<Polkit> {
    let conn = match zbus::blocking::connection::Builder::system()
        .and_then(|b| b.serve_at(AGENT_PATH, agent::Agent)?.build())
    {
        Ok(conn) => conn,
        Err(error) => {
            eprintln!("isla-system: polkit: system bus: {error}");
            return None;
        }
    };
    let watcher = conn.clone();
    std::thread::spawn(move || {
        if let Err(error) = register::watch(&watcher) {
            eprintln!("isla-system: polkit: watching polkitd: {error}");
        }
    });
    Some(Polkit { conn })
}

impl Polkit {
    /// Handles this module's commands; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        match req.cmd.as_str() {
            "polkitAnswer" => answer(req),
            "polkitIdentity" => identity(req),
            "polkitCancel" => send(req, Input::Cancel),
            "polkitResolve" => subject::resolve::handle(req),
            _ => return Err(req),
        }
        Ok(())
    }

    /// The island is gone: every request is cancelled (polkitd hears a
    /// cancellation), and the agent unregisters.
    pub fn close(&self) {
        queue::table().cancel_all();
        std::thread::sleep(std::time::Duration::from_millis(300));
        register::leave(&self.conn);
    }
}

fn send(req: Req, input: Input) {
    let Some(id) = req.u64("request") else {
        return req.fail("invalid", "needs a request id");
    };
    if queue::table().send(id, input) {
        req.ok(json!({}));
    } else {
        req.fail("notFound", "no such request");
    }
}

/// `polkitAnswer {request, response}`: the response (the password) moves
/// out of the request into a buffer zeroed on drop, and goes to the helper
/// once, only while its helper asks (`notAsked` otherwise: the island keeps
/// the text). Neither the reply nor the log ever carries it.
fn answer(mut req: Req) {
    let Some(Value::String(text)) = req.args.remove("response") else {
        return req.fail("invalid", "polkitAnswer needs a response");
    };
    let response = Zeroizing::new(text);
    let Some(id) = req.u64("request") else {
        return req.fail("invalid", "needs a request id");
    };
    if response.len() > MAX_RESPONSE || response.contains(['\n', '\0']) {
        return req.fail("invalid", "the response is too long or has a line break");
    }
    let asked = queue::table().take_asked(id);
    match asked {
        None => req.fail("notFound", "no such request"),
        Some(false) => req.fail("notAsked", "the helper is not asking"),
        Some(true) => send(req, Input::Answer(response)),
    }
}

/// `polkitIdentity {request, uid}`: authenticate as another of the
/// request's users; the helper starts again for that user.
fn identity(req: Req) {
    match req.u64("uid").and_then(|uid| u32::try_from(uid).ok()) {
        Some(uid) => send(req, Input::Identity(uid)),
        None => req.fail("invalid", "polkitIdentity needs a uid"),
    }
}
