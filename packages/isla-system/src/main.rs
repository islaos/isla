//! isla-system: the system helper of the Isla island shell. Today the BlueZ
//! pairing agent: bluetoothd's questions become `request` events, the
//! island's answers go back. JSON requests on stdin, one per line, replies
//! and events on stdout (PROTOCOL.md). Each area is a module with its own
//! `handle`; the sampler of the System glance joins as another one.
//!
//! `ISLA_BT_DEFAULT_AGENT=1` registers the agent as BlueZ's default.

mod bluez;
mod proto;

use std::io::BufRead;

use proto::Req;

fn main() {
    proto::event("ready", serde_json::json!({ "version": env!("CARGO_PKG_VERSION") }));
    let default_agent = std::env::var("ISLA_BT_DEFAULT_AGENT").is_ok_and(|v| v == "1");
    let bluez = bluez::start(default_agent);
    for line in std::io::stdin().lock().lines() {
        let Ok(line) = line else { break };
        if line.trim().is_empty() {
            continue;
        }
        match Req::parse(&line) {
            Ok(req) => dispatch(bluez.as_ref(), req),
            Err(error) => eprintln!("isla-system: {error:#}"),
        }
    }
    // stdin closed: the island is gone, and nothing may stay accepted.
    if let Some(bluez) = &bluez {
        bluez.close();
    }
    std::process::exit(0);
}

fn dispatch(bluez: Option<&bluez::Bluez>, req: Req) {
    let req = match bluez {
        Some(bluez) => match bluez.handle(req) {
            Ok(()) => return,
            Err(req) => req,
        },
        None => req,
    };
    match req.cmd.as_str() {
        "answer" | "pair" | "cancelPair" | "agent" => req.fail("offline", "no system bus"),
        _ => {
            let message = format!("unknown command {}", req.cmd);
            req.fail("unknown", &message);
        }
    }
}
