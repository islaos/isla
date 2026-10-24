//! power-profiles-daemon holds on the system bus, kept on one connection for
//! the life of the process: the daemon drops a hold when its holder leaves
//! the bus, so the island's holds end with it. PROTOCOL.md, "Power profile
//! holds".

use std::collections::BTreeSet;
use std::sync::{Mutex, MutexGuard, PoisonError};

use serde_json::json;
use zbus::MatchRule;
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::{Connection, MessageIterator};
use zbus::message::{Message, Type};
use zbus::names::{BusName, WellKnownName};

use crate::proto::{self, Req};

const PPD: &str = "org.freedesktop.UPower.PowerProfiles";
const PPD_PATH: &str = "/org/freedesktop/UPower/PowerProfiles";
const APP_ID: &str = "Isla";
const PROFILES: [&str; 2] = ["performance", "power-saver"];

/// The cookies of the holds this helper made and still has.
#[derive(Default)]
struct Holds(BTreeSet<u32>);

impl Holds {
    fn add(&mut self, cookie: u32) {
        self.0.insert(cookie);
    }

    /// Forgets a hold; false when it is not one of ours.
    fn take(&mut self, cookie: u32) -> bool {
        self.0.remove(&cookie)
    }
}

static HOLDS: Mutex<Holds> = Mutex::new(Holds(BTreeSet::new()));

fn holds() -> MutexGuard<'static, Holds> {
    HOLDS.lock().unwrap_or_else(PoisonError::into_inner)
}

pub struct Power {
    conn: Connection,
}

/// Holds go through `conn`, which must live as long as the process; a
/// thread follows the daemon's `ProfileReleased`.
pub fn start(conn: &Connection) -> Power {
    let watcher = conn.clone();
    std::thread::spawn(move || {
        if let Err(error) = watch(&watcher) {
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

fn ppd_name() -> BusName<'static> {
    WellKnownName::from_static_str_unchecked(PPD).into()
}

/// Only the daemon itself may end a hold.
fn from_ppd(dbus: &DBusProxy<'_>, message: &Message) -> bool {
    let header = message.header();
    let Some(sender) = header.sender() else { return false };
    dbus.get_name_owner(ppd_name()).is_ok_and(|owner| owner.as_str() == sender.as_str())
}

/// The daemon releases every hold when someone picks a profile by hand:
/// ours are forgotten and announced. Blocks on the signal; polls nothing.
fn watch(conn: &Connection) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    let rule = MatchRule::builder()
        .msg_type(Type::Signal)
        .interface(PPD)?
        .path(PPD_PATH)?
        .member("ProfileReleased")?
        .build();
    for message in MessageIterator::for_match_rule(rule, conn, None)? {
        let Ok(message) = message else { continue };
        if !from_ppd(&dbus, &message) {
            continue;
        }
        let Ok(cookie) = message.body().deserialize::<u32>() else { continue };
        if holds().take(cookie) {
            proto::event("released", json!({ "cookie": cookie }));
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::Holds;

    #[test]
    fn forgets_only_its_own_holds_once() {
        let mut holds = Holds::default();
        holds.add(3);
        holds.add(5);
        assert!(!holds.take(4), "a hold another program made");
        assert!(holds.take(3));
        assert!(!holds.take(3), "released twice");
        assert!(holds.take(5));
    }
}
