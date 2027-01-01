//! A device: who it is and the parts that answer its controls.

mod analog;
mod battery;
mod dpi;
mod eq;
mod headset;
pub mod keyboard;
mod mouse;
mod rate;
mod simple;

use serde_json::{Value, json};

pub use headset::open as open_headset;
pub use mouse::open as open_mouse;

use super::control::Control;
use super::wire::{Fail, Link, Notice, Session, Wire};

/// One feature of a device and the controls it serves.
pub trait Part: Send {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail>;
    /// Writes a value `control.accepts` already passed.
    fn write(&self, session: &mut Session, control: &Control, value: &Value) -> Result<(), Fail>;
}

pub struct Device {
    pub id: String,
    pub kind: &'static str,
    pub name: String,
    pub wire: Box<dyn Wire>,
    /// A keyboard's, None for the rest.
    pub connection: Option<keyboard::Connection>,
    /// Its Bluetooth address, while it is on Bluetooth.
    pub address: Option<String>,
    pub online: bool,
    pub battery: Option<battery::Battery>,
    pub cell: Option<battery::Gauge>,
    pub parts: Vec<Box<dyn Part>>,
    /// The last values read, by part.
    pub controls: Vec<(usize, Control)>,
}

impl Device {
    pub fn new(id: String, kind: &'static str, name: String, wire: Box<dyn Wire>) -> Device {
        let (parts, controls) = (Vec::new(), Vec::new());
        Device {
            id,
            kind,
            name,
            wire,
            connection: None,
            address: None,
            online: true,
            battery: None,
            cell: None,
            parts,
            controls,
        }
    }

    pub fn refresh(&mut self, link: &mut dyn Link, noticed: &mut Option<Notice>) -> Result<(), Fail> {
        let session = &mut Session { link, wire: &*self.wire, noticed };
        let mut controls = Vec::new();
        for (at, part) in self.parts.iter().enumerate() {
            match part.read(session) {
                Ok(found) => controls.extend(found.into_iter().map(|control| (at, control))),
                Err(Fail::Offline) => return Err(Fail::Offline),
                Err(fail) => eprintln!("isla-system: peripherals: {}: {fail:?}", self.kind),
            }
        }
        self.controls = controls;
        self.battery = read_battery(self.cell, session)?;
        Ok(())
    }

    pub fn refresh_battery(&mut self, link: &mut dyn Link, noticed: &mut Option<Notice>) -> Result<(), Fail> {
        let session = &mut Session { link, wire: &*self.wire, noticed };
        self.battery = read_battery(self.cell, session)?;
        Ok(())
    }

    pub fn control(&self, id: &str) -> Option<&(usize, Control)> {
        self.controls.iter().find(|(_, control)| control.id == id)
    }

    pub fn controls_json(&self) -> Value {
        self.controls.iter().map(|(_, control)| control.to_json()).collect()
    }

    pub fn to_json(&self) -> Value {
        let battery = self.battery.map(|b| json!({ "percent": b.percent, "charging": b.charging }));
        json!({ "id": self.id, "kind": self.kind, "name": self.name, "online": self.online,
            "connection": self.connection.map(keyboard::Connection::name), "address": self.address,
            "battery": battery, "controls": self.controls_json() })
    }
}

/// None without a battery feature or with a refused read.
fn read_battery(
    cell: Option<battery::Gauge>,
    session: &mut Session,
) -> Result<Option<battery::Battery>, Fail> {
    if let Some(battery::Gauge::Keyboard(behind)) = cell {
        return keyboard::battery(session, behind);
    }
    match cell.map(|cell| cell.read(session)) {
        Some(Err(Fail::Offline)) => Err(Fail::Offline),
        Some(Ok(battery)) => Ok(Some(battery)),
        _ => Ok(None),
    }
}

/// Bytes as lower case hex, for ids.
pub fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}
