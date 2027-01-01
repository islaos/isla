//! A Keychron keyboard over its cable, Bluetooth or the Keychron Link
//! receiver: which one it is on, and its battery where the firmware tells.

mod models;

use super::super::wire::{Fail, Raw, Session};
use super::Device;
use super::battery::{Battery, Gauge};

/// The receiver's own: who is paired and connected.
const SLOTS: u8 = 0xb2;
/// Not in Keychron's stock firmware (Keychron/qmk_firmware#477).
const BATTERY: u8 = 0xa4;
const CHARGING: u8 = 1;
const KEYCHRON: [u8; 2] = [0x34, 0x34];

/// How a keyboard is reached; the first is preferred when two seem to be.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum Connection {
    Cable,
    Bluetooth,
    Receiver,
}

impl Connection {
    pub fn name(self) -> &'static str {
        match self {
            Connection::Cable => "cable",
            Connection::Bluetooth => "bluetooth",
            Connection::Receiver => "receiver",
        }
    }
}

pub fn id(product: u16) -> String {
    format!("keyboard-3434{product:04x}")
}

fn new(product: u16, name: String, connection: Connection) -> Device {
    let mut keyboard = Device::new(id(product), "keyboard", name, Box::new(Raw));
    keyboard.connection = Some(connection);
    keyboard
}

pub fn cable(session: &mut Session, product: u16, name: &str) -> Device {
    let mut keyboard = new(product, name.to_string(), Connection::Cable);
    keyboard.cell = Some(Gauge::Keyboard(None));
    keyboard.online = keyboard.refresh(session.link, session.noticed).is_ok();
    keyboard
}

/// Its battery is BlueZ's to tell, by `address`.
pub fn bluetooth(product: u16, name: &str, address: &str) -> Device {
    let mut keyboard = new(product, name.to_string(), Connection::Bluetooth);
    keyboard.address = Some(address.to_string());
    keyboard
}

/// None while no keyboard is connected to the receiver.
pub fn receiver(session: &mut Session) -> Option<Device> {
    let product = connected(session).ok()??;
    let mut keyboard = new(product, models::name(product), Connection::Receiver);
    keyboard.cell = Some(Gauge::Keyboard(Some(product)));
    keyboard.online = keyboard.refresh(session.link, session.noticed).is_ok();
    Some(keyboard)
}

/// The keyboard connected to the receiver: a count, then `vendor product
/// connected` per slot. Keychron's mice are 0xd0xx.
pub fn connected(session: &mut Session) -> Result<Option<u16>, Fail> {
    let data = session.call(SLOTS, 0, &[])?;
    let (count, slots) = data.split_first().ok_or(Fail::Short)?;
    Ok(slots.as_chunks::<5>().0.iter().take(usize::from(*count)).find_map(|slot| match slot {
        [v0, v1, low, high, on] if [*v0, *v1] == KEYCHRON && *high != 0xd0 && *on != 0 => {
            Some(u16::from_le_bytes([*low, *high]))
        }
        _ => None,
    }))
}

/// `behind` is the keyboard the receiver must still be connected to. One
/// that says nothing of its battery is not offline.
pub fn battery(session: &mut Session, behind: Option<u16>) -> Result<Option<Battery>, Fail> {
    if behind.is_some() && connected(session)? != behind {
        return Err(Fail::Offline);
    }
    match session.get::<4>(BATTERY, 0, &[]) {
        Ok([percent @ 0..=100, _, _, status]) => Ok(Some(Battery { percent, charging: status == CHARGING })),
        _ => Ok(None),
    }
}
