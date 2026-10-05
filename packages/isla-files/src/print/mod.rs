//! Printing over IPP to the local CUPS. PROTOCOL.md, "Print".
//!
//! CUPS is reached on its domain socket (`/run/cups/cups.sock`) when it
//! exists: only there can a job's owner prove who they are (`PeerCred`),
//! which the default policy wants for Cancel-Job. `ISLA_CUPS`
//! (`http://host:port`) forces HTTP, as does a missing socket, in which
//! case CUPS listens on `http://localhost:631`.

mod cups;
mod document;
pub mod http;
mod ipp;
mod job;
mod names;
mod printers;

use crate::proto::{Handled, Req};

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "printers" => req.spawn(|_| printers::list()),
        "printerOptions" => req.spawn(|req| printers::options(&req.str("printer")?)),
        "print" => req.spawn(job::print),
        "printJobs" => req.spawn(job::list),
        "cancelPrint" => req.spawn(job::cancel),
        _ => return Err(req),
    }
    Ok(())
}
