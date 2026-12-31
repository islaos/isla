//! Settings > Display: each monitor's own controls over DDC/CI (`/dev/i2c-N`); only the buses of connected screens, and a fake monitor inside a sandbox. PROTOCOL.md, "Monitors".

mod controls;
mod ddc;
mod fake;
mod link;
mod queue;
mod sysfs;
mod table;

#[cfg(test)]
mod tests;

use std::sync::LazyLock;

use serde_json::{Value, json};

use crate::proto::Req;
use crate::sandbox;
use queue::Queues;
use table::Control;

/// Linux numbers its i2c buses from 0; no machine has more than this.
const LAST_BUS: u64 = 255;

/// The fence is resolved at the first request; no device is opened before.
static QUEUES: LazyLock<Queues> = LazyLock::new(|| Queues::new(sandbox::owned()));

/// Handles the `monitor*` commands; anything else comes back.
pub fn handle(req: Req) -> Result<(), Req> {
    match req.cmd.as_str() {
        "monitorRead" => push(req, None),
        "monitorSet" => match change(&req) {
            Ok(change) => push(req, Some(change)),
            Err(message) => req.fail("invalid", message),
        },
        _ => return Err(req),
    }
    Ok(())
}

fn push(req: Req, change: Option<(&'static Control, Value)>) {
    match req.u64("bus").filter(|bus| *bus <= LAST_BUS) {
        Some(bus) => QUEUES.push(bus, queue::Job { req, change }),
        None => req.fail("invalid", "bus: not an i2c bus number"),
    }
}

/// The control and value of a `monitorSet`; the value is checked against
/// the monitor's own maximum later.
fn change(req: &Req) -> Result<(&'static Control, Value), &'static str> {
    let control = req.str("control").and_then(table::find).ok_or("control: unknown")?;
    let value = req.get("value").ok_or("value: missing")?;
    Ok((control, json!(value)))
}
