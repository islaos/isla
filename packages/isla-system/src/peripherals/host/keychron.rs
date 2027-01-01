//! Telling a Keychron node apart: the Link receiver, a keyboard on its
//! cable, or one on Bluetooth.

use super::super::hub::Bus;

const KEYCHRON: u32 = 0x3434;
const USB: u32 = 0x03;
const BLUETOOTH: u32 = 0x05;
/// The Keychron Link, with USB-A and with USB-C.
const LINKS: [u16; 2] = [0xd030, 0xd031];
/// Raw HID's usage page, 0xff60, opens the descriptor of its interface.
const RAW: [u8; 3] = [0x06, 0x60, 0xff];

/// Bus, vendor and product of a uevent's `HID_ID`.
fn ids(id: &str) -> Option<(u32, u32, u16)> {
    let mut parts = id.split(':').map_while(|part| u32::from_str_radix(part, 16).ok());
    Some((parts.next()?, parts.next()?, u16::try_from(parts.next()?).ok()?))
}

/// `id`, `name` and `uniq` are the uevent's `HID_ID`, `HID_NAME`, `HID_UNIQ`.
pub fn bus(id: &str, name: &str, uniq: &str, descriptor: &[u8]) -> Option<Bus> {
    let (bus, _, product) = ids(id).filter(|(_, vendor, _)| *vendor == KEYCHRON)?;
    let raw = bus == USB && descriptor.starts_with(&RAW);
    if raw && LINKS.contains(&product) {
        return Some(Bus::Receiver);
    }
    // Its mice and other receivers.
    if product >> 8 == 0xd0 {
        return None;
    }
    if raw {
        return Some(Bus::Cable(product, clean(name)));
    }
    (bus == BLUETOOTH).then(|| Bus::Bluetooth(product, clean(name), uniq.to_uppercase()))
}

/// The kernel puts the maker before a product that already names it.
fn clean(name: &str) -> String {
    let mut words: Vec<&str> = name.split_whitespace().collect();
    words.dedup();
    words.join(" ")
}
