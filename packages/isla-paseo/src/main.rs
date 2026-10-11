//! isla-paseo: the Paseo helper of the Isla island shell. Talks to the
//! Paseo daemon over its WebSocket and reports its agents, their prompts
//! and how they end; the island answers prompts through it. JSON requests
//! on stdin, one per line, replies and events on stdout (PROTOCOL.md).
//!
//! `ISLA_PASEO_FAKE=1` runs a scripted fake daemon instead (fake/).

mod daemon;
mod fake;
mod normalize;
mod proto;
mod tracker;

use std::io::BufRead;
use std::sync::mpsc;

use proto::Req;

fn main() {
    let fake = fake::enabled();
    proto::event("ready", serde_json::json!({ "version": env!("CARGO_PKG_VERSION"), "fake": fake }));
    let (requests, inbox) = mpsc::channel::<Req>();
    std::thread::spawn(move || {
        for line in std::io::stdin().lock().lines() {
            let Ok(line) = line else { break };
            if line.trim().is_empty() {
                continue;
            }
            match Req::parse(&line) {
                Ok(req) => {
                    if requests.send(req).is_err() {
                        break;
                    }
                }
                Err(error) => eprintln!("isla-paseo: {error:#}"),
            }
        }
        // stdin closed: the island is gone.
        std::process::exit(0);
    });
    if fake {
        fake::run(inbox);
    } else {
        daemon::run(inbox);
    }
}
