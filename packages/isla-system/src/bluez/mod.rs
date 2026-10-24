//! BlueZ on the system bus: the pairing agent (`org.bluez.Agent1`) whose
//! requests the island answers, and the island's pair and cancel calls,
//! made from this connection so BlueZ asks this agent. PROTOCOL.md,
//! "Bluetooth".

mod agent;
mod ask;
mod device;
mod flood;
mod manager;
mod table;
mod words;

use std::sync::{LazyLock, Mutex, MutexGuard, PoisonError};
use std::time::Duration;

use serde_json::json;
use zbus::blocking::Connection;

use crate::proto::Req;
use table::{Answer, Table, decide};

pub const BLUEZ: &str = "org.bluez";
pub const AGENT_PATH: &str = "/org/isla/bluez/agent";
/// A request nobody answers is declined after this.
pub const TIMEOUT: Duration = Duration::from_secs(30);

static TABLE: LazyLock<Mutex<Table>> = LazyLock::new(Default::default);

fn table() -> MutexGuard<'static, Table> {
    TABLE.lock().unwrap_or_else(PoisonError::into_inner)
}

pub struct Bluez {
    conn: Connection,
}

/// Serves the agent on the system bus and registers it whenever bluetoothd
/// is there. None without a system bus.
pub fn start(default_agent: bool) -> Option<Bluez> {
    let conn = match zbus::blocking::connection::Builder::system()
        .and_then(|b| b.serve_at(AGENT_PATH, agent::Agent)?.build())
    {
        Ok(conn) => conn,
        Err(error) => {
            eprintln!("isla-system: system bus: {error}");
            return None;
        }
    };
    let watcher = conn.clone();
    std::thread::spawn(move || {
        if let Err(error) = manager::watch(&watcher, default_agent) {
            eprintln!("isla-system: watching bluetoothd: {error}");
        }
    });
    Some(Bluez { conn })
}

impl Bluez {
    /// Handles this module's commands; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        match req.cmd.as_str() {
            "answer" => answer(req),
            "pair" => self.pair(req),
            "cancelPair" => self.cancel_pair(req),
            "agent" => {
                let default = req.bool("default").unwrap_or(false);
                match manager::set_default(&self.conn, default) {
                    Ok(()) => req.ok(json!({})),
                    Err(error) => req.fail("failed", &error.to_string()),
                }
            }
            _ => return Err(req),
        }
        Ok(())
    }

    /// The island is gone: every waiting request is declined, the replies
    /// get a moment to leave, and the agent unregisters.
    pub fn close(&self) {
        table().end_all(&Answer::Closed);
        std::thread::sleep(Duration::from_millis(300));
        manager::leave(&self.conn);
    }

    fn pair(&self, req: Req) {
        let Some(path) = device_path(&req) else {
            return req.fail("invalid", "pair needs a BlueZ device path");
        };
        // Without the agent BlueZ would ask another one (or pair with no
        // question): the island pairs only through its own.
        if !manager::registered() {
            return req.fail("offline", "the agent is not registered");
        }
        let conn = self.conn.clone();
        std::thread::spawn(move || {
            table().begin_pair(&path);
            let result = device::pair(&conn, &path);
            table().end_pair(&path);
            table().end_device(&path, &Answer::Ended, std::time::Instant::now());
            match result {
                Ok(()) => {
                    device::trust(&conn, &path);
                    req.ok(json!({}));
                }
                Err(error) => req.fail(device::pair_error(&error), &error.to_string()),
            }
        });
    }

    fn cancel_pair(&self, req: Req) {
        let Some(path) = device_path(&req) else {
            return req.fail("invalid", "cancelPair needs a BlueZ device path");
        };
        let conn = self.conn.clone();
        std::thread::spawn(move || match device::cancel_pairing_now(&conn, &path) {
            Ok(()) => req.ok(json!({})),
            Err(error) => req.fail("failed", &error.to_string()),
        });
    }
}

fn device_path(req: &Req) -> Option<String> {
    let path = req.str("device")?;
    let valid = path.starts_with("/org/bluez/") && zbus::zvariant::ObjectPath::try_from(path).is_ok();
    valid.then(|| path.to_owned())
}

/// `answer {request, accept, pin?}`: only an explicit accept with a PIN or
/// passkey of the right shape lets a pairing through; an unknown request
/// accepts nothing.
fn answer(req: Req) {
    let Some(id) = req.u64("request") else {
        return req.fail("invalid", "answer needs a request id");
    };
    let Some(kind) = table().kind(id) else {
        return req.fail("notFound", "no such request");
    };
    let pin = req.str("pin").unwrap_or("");
    let answer = match decide(kind, req.bool("accept"), pin) {
        Ok(answer) => answer,
        Err(fault) => return req.fail("invalid", fault),
    };
    if table().answer(id, answer) {
        req.ok(json!({}));
    } else {
        req.fail("notFound", "no such request");
    }
}
