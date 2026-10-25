//! isla-calendar: the calendar helper of the Isla island shell. Lists the
//! Google accounts of GNOME Online Accounts, asks GOA for their access
//! tokens and talks to the Google Calendar API v3; JSON requests on stdin,
//! one per line, replies and events on stdout (PROTOCOL.md).
//!
//! `ISLA_CALENDAR_FAKE=1` answers from a fixture instead (fake/).

mod fake;
mod feed;
mod goa;
mod google;
mod ics;
mod model;
mod panel;
mod proto;
mod sync;
mod view;
mod writes;

use std::io::BufRead;

use proto::{Handled, Req};

/// Real mode's request handlers, tried in order until one takes it; the
/// derived view's come first in both modes.
const HANDLERS: &[fn(Req) -> Handled] =
    &[view::handle, sync::handle, writes::handle, feed::handle, panel::handle];
const FAKE: &[fn(Req) -> Handled] = &[view::handle, fake::handle];

fn main() {
    let fake = fake::enabled();
    let handlers: &[fn(Req) -> Handled] = if fake { FAKE } else { HANDLERS };
    if fake {
        fake::start();
    }
    proto::event("ready", serde_json::json!({ "version": env!("CARGO_PKG_VERSION"), "fake": fake }));
    view::start();
    // After `ready`: GOA's watch and the sync worker may speak right away.
    if !fake {
        sync::start();
    }
    for line in std::io::stdin().lock().lines() {
        let Ok(line) = line else { break };
        if line.trim().is_empty() {
            continue;
        }
        match Req::parse(&line) {
            Ok(req) => dispatch(handlers, req),
            Err(error) => eprintln!("isla-calendar: {error:#}"),
        }
    }
    // stdin closed: the island is gone.
}

fn dispatch(handlers: &[fn(Req) -> Handled], mut req: Req) {
    for handler in handlers {
        match handler(req) {
            Ok(()) => return,
            Err(back) => req = back,
        }
    }
    let cmd = req.cmd.clone();
    req.fail("invalid", format!("unknown command `{cmd}`"));
}
