//! Settings > Display: each monitor's own controls over DDC/CI (`/dev/i2c-N`); only the buses of connected screens, and a fake monitor inside a sandbox. PROTOCOL.md, "Monitors".

mod controls;
mod ddc;
mod desk;
mod fake;
mod link;
mod queue;
mod session;
mod sysfs;
mod table;

#[cfg(test)]
mod tests;

use std::sync::LazyLock;

use serde_json::json;

use crate::proto::Req;
use crate::sandbox;
use queue::Queues;
use session::Action;
use table::Control;

/// Linux numbers its i2c buses from 0; no machine has more than this.
const LAST_BUS: u64 = 255;

/// The fence is resolved at the first request; no device is opened before.
static QUEUES: LazyLock<Queues> = LazyLock::new(|| Queues::new(sandbox::owned()));

/// Handles the `monitor*` commands; anything else comes back.
pub fn handle(req: Req) -> Result<(), Req> {
    let action = match req.cmd.as_str() {
        "monitorRead" => read(&req),
        "monitorSet" => change(&req),
        _ => return Err(req),
    };
    match action {
        Ok(action) => push(req, action),
        Err(message) => req.fail("invalid", message),
    }
    Ok(())
}

fn push(req: Req, action: Action) {
    match req.u64("bus").filter(|bus| *bus <= LAST_BUS) {
        Some(bus) => QUEUES.push(bus, queue::Job { req, action }),
        None => req.fail("invalid", "bus: not an i2c bus number"),
    }
}

fn named(req: &Req) -> Result<&'static Control, &'static str> {
    req.str("control").and_then(table::find).ok_or("control: unknown")
}

/// `monitorRead` reads every control unless it names one.
fn read(req: &Req) -> Result<Action, &'static str> {
    let only = req.get("control").map(|_| named(req)).transpose()?;
    Ok(Action::Read(only))
}

/// The control and value of a `monitorSet`; the value is checked against
/// the monitor's own maximum later.
fn change(req: &Req) -> Result<Action, &'static str> {
    let control = named(req)?;
    let value = req.get("value").ok_or("value: missing")?;
    Ok(Action::Write(control, json!(value)))
}
