//! isla-files: the file manager and picker core of the Isla island shell.
//! Reads JSON requests from stdin, one per line, and writes replies and
//! events to stdout (PROTOCOL.md). The island starts it on first use.

mod entry;
mod fs;
mod preview;
mod print;
mod proto;
mod scan;
mod search;
mod thumbs;

use std::io::BufRead;

use proto::{Handled, Req};

/// Every module's request handler, tried in order until one takes it.
const HANDLERS: &[fn(Req) -> Handled] =
    &[fs::handle, thumbs::handle, search::handle, preview::handle, print::handle, scan::handle];

fn main() {
    fs::start();
    proto::event(
        "ready",
        serde_json::json!({
            "version": env!("CARGO_PKG_VERSION"),
            "home": entry::home().to_string_lossy(),
        }),
    );
    for line in std::io::stdin().lock().lines() {
        let Ok(line) = line else { break };
        if line.trim().is_empty() {
            continue;
        }
        match Req::parse(&line) {
            Ok(req) => dispatch(req),
            Err(error) => eprintln!("isla-files: {error:#}"),
        }
    }
    // stdin closed: the island is gone.
}

fn dispatch(mut req: Req) {
    for handler in HANDLERS {
        match handler(req) {
            Ok(()) => return,
            Err(back) => req = back,
        }
    }
    let cmd = req.cmd.clone();
    req.err(format!("unknown command `{cmd}`"));
}
