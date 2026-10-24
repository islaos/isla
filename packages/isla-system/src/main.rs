//! isla-system: the system helper of the Isla island shell. The BlueZ
//! pairing agent (bluetoothd's questions become `request` events, the
//! island's answers go back), logind's session actions, power profile holds
//! and GameMode's clients. JSON requests on stdin, one per line, replies
//! and events on stdout (PROTOCOL.md). Each area is a module with its own
//! `handle`; the sampler of the System glance joins as another one.
//!
//! `ISLA_BT_DEFAULT_AGENT=1` registers the agent as BlueZ's default.
//!
//! Inside an isla-sandbox (`ISLA_SANDBOX_OWNED`), the system bus is used
//! only when `DBUS_SYSTEM_BUS_ADDRESS` is the sandbox's own: otherwise no
//! area connects, and session actions, power holds and BlueZ answer
//! `offline`, so a sandbox never reboots or pairs the real machine.

mod bluez;
mod gamemode;
mod login;
mod power;
mod proto;
mod sandbox;
mod sleep;

use std::io::BufRead;

use proto::Req;
use zbus::blocking::Connection;

struct Areas {
    bluez: Option<bluez::Bluez>,
    /// The system connection of the session actions and the power holds,
    /// kept for the whole process: the holds live as long as it does.
    system: Option<Connection>,
    power: Option<power::Power>,
}

fn main() {
    proto::event("ready", serde_json::json!({ "version": env!("CARGO_PKG_VERSION") }));
    let default_agent = std::env::var("ISLA_BT_DEFAULT_AGENT").is_ok_and(|v| v == "1");
    let areas = if sandbox::system_allowed() {
        let system = Connection::system().map_err(|error| eprintln!("isla-system: system bus: {error}")).ok();
        if let Some(conn) = &system {
            sleep::start(conn);
        }
        Areas { bluez: bluez::start(default_agent), power: system.as_ref().map(power::start), system }
    } else {
        eprintln!("isla-system: in a sandbox without its own system bus: no system actions");
        Areas { bluez: None, power: None, system: None }
    };
    gamemode::start();
    for line in std::io::stdin().lock().lines() {
        let Ok(line) = line else { break };
        if line.trim().is_empty() {
            continue;
        }
        match Req::parse(&line) {
            Ok(req) => dispatch(&areas, req),
            Err(error) => eprintln!("isla-system: {error:#}"),
        }
    }
    // stdin closed: the island is gone, and nothing may stay accepted.
    // The power holds go with the process.
    if let Some(bluez) = &areas.bluez {
        bluez.close();
    }
    std::process::exit(0);
}

fn dispatch(areas: &Areas, mut req: Req) {
    if let Some(bluez) = &areas.bluez {
        let Err(rest) = bluez.handle(req) else { return };
        req = rest;
    }
    if let Some(conn) = &areas.system {
        let Err(rest) = login::handle(conn, req) else { return };
        req = rest;
    }
    if let Some(power) = &areas.power {
        let Err(rest) = power.handle(req) else { return };
        req = rest;
    }
    match req.cmd.as_str() {
        "answer" | "pair" | "cancelPair" | "agent" | "session" | "hold" | "release" => {
            req.fail("offline", "no system bus")
        }
        _ => {
            let message = format!("unknown command {}", req.cmd);
            req.fail("unknown", &message);
        }
    }
}
