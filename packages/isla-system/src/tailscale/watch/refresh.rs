//! The refresher: one look at status and prefs per settled wake.

use std::sync::Mutex;
use std::sync::mpsc::Receiver;
use std::time::Duration;

use serde_json::Value;

use super::{Sent, current, emit};
use crate::tailscale::{PREFS, STATUS, User, event, http};

/// A burst of notifications within this is one look.
const SETTLE: Duration = Duration::from_millis(150);

/// The refresher: each wake, after the settle, one look at status and
/// prefs. It ends with the stream thread (its sender dropped).
pub(super) fn refresh(socket: &str, generation: u64, sent: &Mutex<Sent>, woken: &Receiver<()>, user: &User) {
    while woken.recv().is_ok() {
        std::thread::sleep(SETTLE);
        while woken.try_recv().is_ok() {}
        if !current(sent, generation) {
            return;
        }
        match look(socket, user) {
            Ok(value) => emit(sent, generation, value),
            Err(error) => eprintln!("isla-system: tailscale status: {error}"),
        }
    }
}

fn look(socket: &str, user: &User) -> Result<Value, String> {
    let status = get(socket, STATUS)?;
    let prefs = get(socket, PREFS)?;
    Ok(event::build(&status, event::is_operator(&prefs, user.uid, &user.name)))
}

fn get(socket: &str, path: &str) -> Result<Value, String> {
    let response = http::request(socket, "GET", path, None).map_err(|error| error.to_string())?;
    if response.status != 200 {
        return Err(format!("{path}: HTTP {}: {}", response.status, response.first_line()));
    }
    serde_json::from_slice(&response.body).map_err(|error| format!("{path}: {error}"))
}
