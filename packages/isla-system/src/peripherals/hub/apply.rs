//! Writing to a device: what the user asks now, and what they asked before.

use std::time::Duration;

use serde_json::Value;

use super::super::device::Device;
use super::super::store::Store;
use super::super::wire::{Fail, Link, Notice, Session};
use super::Hub;

/// An error code of PROTOCOL.md and a message for the log.
pub type Refusal = (&'static str, String);

pub fn refresh(link: &mut dyn Link, noticed: &mut Option<Notice>, device: &mut Device) {
    device.online = device.refresh(link, noticed).is_ok();
}

fn write(
    link: &mut dyn Link,
    noticed: &mut Option<Notice>,
    device: &Device,
    control: &str,
    value: &Value,
) -> Result<(), Refusal> {
    let Some((part, control)) = device.control(control) else {
        return Err(("notFound", format!("no control {control}")));
    };
    if !control.accepts(value) {
        return Err(("invalid", format!("value: {} cannot take {value}", control.id)));
    }
    if let Some(blocker) = control.blocked_by {
        return Err(("invalid", format!("{} is blocked by {blocker}", control.id)));
    }
    let mut session = Session { link, wire: &*device.wire, noticed };
    device.parts[*part].write(&mut session, control, value).map_err(|fail| match fail {
        Fail::Offline => ("offline", "the device does not answer".to_string()),
        other => ("failed", format!("{other:?}")),
    })
}

/// A device may answer with the old value while it changes over.
const SETTLE: Duration = Duration::from_millis(150);
const LOOKS: usize = 4;

fn holds(device: &Device, control: &str, value: &Value) -> bool {
    device.control(control).is_some_and(|(_, control)| {
        let json = control.to_json();
        json["value"] == *value || json["values"] == *value
    })
}

/// Reads the device back until it holds `value`, or keeps its own.
fn settle(
    link: &mut dyn Link,
    noticed: &mut Option<Notice>,
    device: &mut Device,
    control: &str,
    value: &Value,
) {
    refresh(link, noticed, device);
    for _ in 1..LOOKS {
        if holds(device, control, value) {
            return;
        }
        std::thread::sleep(SETTLE);
        refresh(link, noticed, device);
    }
}

/// Writes back every remembered value the device no longer has, in the
/// controls' order: the onboard profile comes first and unblocks the rest.
pub fn restore(link: &mut dyn Link, noticed: &mut Option<Notice>, device: &mut Device, store: &Store) {
    let ids: Vec<&str> = device.controls.iter().map(|(_, c)| c.id).collect();
    for id in ids {
        let Some(value) = store.get(&device.id, id) else { continue };
        if device.control(id).is_none() || holds(device, id, value) {
            continue;
        }
        match write(link, noticed, device, id, value) {
            Ok(()) => refresh(link, noticed, device),
            Err((_, message)) => eprintln!("isla-system: peripherals: restore: {message}"),
        }
    }
}

impl Hub {
    /// `peripheralSet`: the device's controls as read back.
    pub fn set(&mut self, id: &str, control: &str, value: &Value) -> Result<Value, Refusal> {
        let found = self.nodes.iter_mut().find_map(|node| {
            let at = node.devices.iter().position(|d| d.id == id)?;
            Some((&mut node.link, &mut node.noticed, &mut node.devices[at]))
        });
        let Some((link, noticed, device)) = found else {
            return Err(("notFound", format!("no device {id}")));
        };
        if !device.online {
            return Err(("offline", "the device does not answer".to_string()));
        }
        write(&mut **link, noticed, device, control, value)?;
        settle(&mut **link, noticed, device, control, value);
        let kept = device.control(control).map(|(_, c)| c.to_json());
        // The value as the device took it (dpi snaps to its list).
        let read = kept.and_then(|c| c.get("value").or_else(|| c.get("values")).cloned());
        self.store.set(&device.id, control, read.unwrap_or_else(|| value.clone()));
        if control == "onboardProfile" {
            restore(&mut **link, noticed, device, &self.store);
        }
        Ok(device.controls_json())
    }
}
