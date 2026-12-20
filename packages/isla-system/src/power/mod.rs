//! power-profiles-daemon holds on the system bus, kept on one connection for
//! the life of the process: the daemon drops a hold when its holder leaves
//! the bus, so the island's holds end with it. PROTOCOL.md, "Power profile
//! holds".

mod holds;
mod watch;

use serde_json::json;
use zbus::blocking::Connection;

use crate::proto::{self, Req};
use holds::holds;

const PPD: &str = "org.freedesktop.UPower.PowerProfiles";
const PPD_PATH: &str = "/org/freedesktop/UPower/PowerProfiles";
const APP_ID: &str = "Isla";
const PROFILES: [&str; 2] = ["performance", "power-saver"];

pub struct Power {
    conn: Connection,
}

/// Holds go through `conn`, which must live as long as the process; a
/// thread follows the daemon's `ProfileReleased`.
pub fn start(conn: &Connection) -> Power {
    let watcher = conn.clone();
    std::thread::spawn(move || {
        if let Err(error) = watch::watch(&watcher) {
            eprintln!("isla-system: watching power-profiles-daemon: {error}");
        }
    });
    Power { conn: conn.clone() }
}

impl Power {
    /// Handles this module's commands; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        match req.cmd.as_str() {
            "hold" => self.hold(req),
            "release" => self.release(req),
            _ => return Err(req),
        }
        Ok(())
    }

    fn hold(&self, req: Req) {
        let Some(profile) = req.str("profile").filter(|p| PROFILES.contains(p)).map(str::to_owned) else {
            return req.fail("invalid", "hold needs profile performance or power-saver");
        };
        let reason = req.str("reason").unwrap_or(APP_ID).to_owned();
        let conn = self.conn.clone();
        std::thread::spawn(move || {
            let reply =
                conn.call_method(Some(PPD), PPD_PATH, Some(PPD), "HoldProfile", &(profile, reason, APP_ID));
            match reply.and_then(|m| m.body().deserialize::<u32>()) {
                Ok(cookie) => {
                    holds().add(cookie);
                    req.ok(json!({ "cookie": cookie }));
                }
                Err(error) => req.fail("failed", &proto::bus_message(&error)),
            }
        });
    }

    fn release(&self, req: Req) {
        let Some(cookie) = req.u64("cookie").and_then(|c| u32::try_from(c).ok()) else {
            return req.fail("invalid", "release needs a cookie");
        };
        if !holds().take(cookie) {
            return req.fail("notFound", "no such hold");
        }
        let conn = self.conn.clone();
        std::thread::spawn(move || {
            match conn.call_method(Some(PPD), PPD_PATH, Some(PPD), "ReleaseProfile", &(cookie,)) {
                Ok(_) => req.ok(json!({})),
                Err(error) => req.fail("failed", &proto::bus_message(&error)),
            }
        });
    }
}
