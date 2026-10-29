//! isla-mail: the mail helper of the Isla island shell. Lists the Google
//! accounts of GNOME Online Accounts, asks GOA for their access tokens and
//! reads and sends Gmail over IMAP and SMTP with XOAUTH2; JSON requests on
//! stdin, one per line, replies and events on stdout (PROTOCOL.md).
//!
//! `ISLA_MAIL_FAKE=1` answers from a fixture instead (fake/).

mod fake;
mod files;
mod goa;
mod imap;
mod mime;
mod model;
mod panel;
mod proto;
mod real;
mod rules;
mod smtp;
mod threads;

use std::io::BufRead;

use proto::{Handled, Req};

/// Real mode's request handlers, tried in order until one takes it.
const HANDLERS: &[fn(Req) -> Handled] = &[real::handle, panel::handle];
const FAKE: &[fn(Req) -> Handled] = &[fake::handle];

fn main() {
    let fake = fake::enabled();
    let handlers: &[fn(Req) -> Handled] = if fake { FAKE } else { HANDLERS };
    if fake {
        fake::start();
    }
    std::thread::spawn(files::clean_opened);
    proto::event("ready", serde_json::json!({ "version": env!("CARGO_PKG_VERSION"), "fake": fake }));
    // After `ready`: GOA's watch and the watchers may speak right away.
    if !fake {
        real::start();
    }
    for line in std::io::stdin().lock().lines() {
        let Ok(line) = line else { break };
        if line.trim().is_empty() {
            continue;
        }
        match Req::parse(&line) {
            Ok(req) => dispatch(handlers, req),
            Err(error) => eprintln!("isla-mail: {error:#}"),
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

/// Now, Unix ms.
pub fn now_ms() -> i64 {
    chrono::Utc::now().timestamp_millis()
}
