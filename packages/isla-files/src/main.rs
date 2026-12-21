//! isla-files: the file manager and picker core of the Isla island shell.
//! Reads JSON requests from stdin, one per line, and writes replies and
//! events to stdout (PROTOCOL.md). The island starts it with the shell; it
//! also serves other apps on the session bus (bus/).
//!
//! `isla-files open [PATH|URI...]` and `isla-files wake NAME` are the
//! command lines of the desktop entry and the D-Bus activation files;
//! `isla-files jail TOOL ARGS...` is the thumbnail sandbox's (thumbs/), and
//! `isla-files image-thumb PX` the image decoder it runs;
//! `isla-files drive run ID [--manual]` and `isla-files drive due` run
//! Google Drive backups (drive/).

mod bus;
mod drive;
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
const HANDLERS: &[fn(Req) -> Handled] = &[
    fs::handle,
    drive::handle,
    thumbs::handle,
    search::handle,
    preview::handle,
    print::handle,
    scan::handle,
    bus::handle,
];

fn main() {
    // Before anything else: inside bubblewrap, the thumbnail tools' jail.
    let raw: Vec<std::ffi::OsString> = std::env::args_os().skip(1).collect();
    if raw.first().is_some_and(|command| command == "jail") {
        thumbs::jail_main(&raw[1..]);
    }
    // The jailed image decoder: the jail re-executes this binary as it.
    if raw.first().is_some_and(|command| command == "image-thumb") {
        thumbs::helper_main(&raw[1..]);
    }
    let args: Vec<String> = std::env::args().skip(1).collect();
    if let Some(command) = args.first() {
        let run = match command.as_str() {
            "open" => bus::open_cli(&args[1..]),
            "wake" => bus::wake(&args[1..]),
            "drive" => drive::cli(&args[1..]),
            other => Err(anyhow::anyhow!(
                "unknown command `{other}`; usage: isla-files [open PATH...|wake NAME|drive ...]"
            )),
        };
        if let Err(error) = run {
            eprintln!("isla-files: {error:#}");
            std::process::exit(1);
        }
        return;
    }
    fs::start();
    drive::start();
    proto::event(
        "ready",
        serde_json::json!({
            "version": env!("CARGO_PKG_VERSION"),
            "home": entry::home().to_string_lossy(),
        }),
    );
    // After `ready`, so the island knows the core before a pick arrives.
    bus::start();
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
