//! The nodes sysfs lists that are a device's: Logitech ones whose report
//! descriptor speaks HID++ or Centurion, and Keychron's.

use std::path::Path;

use super::super::hub::Bus;
use super::keychron;

const LOGITECH: &str = "046D";
/// The vendor usage pages of the two protocols, and the report id each needs.
const HIDPP: (u16, u8) = (0xff00, 0x11);
const CENTURION_PAGE: u16 = 0xffa0;

pub struct Found {
    /// Changes when the node's name is reused by another device.
    pub key: String,
    pub dev: String,
    pub bus: Bus,
}

/// `(usage page, report id)` of each report the descriptor declares.
pub fn parse(mut bytes: &[u8]) -> Vec<(u16, u8)> {
    let (mut page, mut out) = (0u16, Vec::new());
    while let Some((&head, rest)) = bytes.split_first() {
        // A long item (0xfe) gives its size in the next byte.
        let size = match head {
            0xfe => rest.first().map_or(0, |&n| usize::from(n) + 2),
            _ => [0, 1, 2, 4][usize::from(head & 3)],
        };
        let Some((data, after)) = rest.split_at_checked(size) else { break };
        let value = data.iter().rev().fold(0u32, |acc, &b| acc << 8 | u32::from(b));
        match head & 0xfc {
            0x04 => page = value as u16,
            0x84 => out.push((page, value as u8)),
            _ => {}
        }
        bytes = after;
    }
    out
}

pub fn bus(descriptor: &[u8], name: &str) -> Option<Bus> {
    let reports = parse(descriptor);
    if reports.contains(&HIDPP) {
        return Some(Bus::Hidpp);
    }
    let (_, id) = *reports.iter().find(|(p, id)| *p == CENTURION_PAGE && matches!(id, 0x50 | 0x51))?;
    let name = name.strip_prefix("Logitech ").unwrap_or(name);
    let name = name.split(" - ").next().unwrap_or(name);
    Some(Bus::Centurion(id, name.to_string()))
}

fn field<'a>(uevent: &'a str, key: &str) -> &'a str {
    let line = uevent.lines().find_map(|l| l.strip_prefix(key)?.strip_prefix('='));
    line.unwrap_or("")
}

/// The kernel's per device children of a receiver (`.../input2:1`) repeat
/// what the receiver's own node reaches, and carry the mouse's movement too.
fn child(phys: &str) -> bool {
    phys.rsplit_once("/input").is_some_and(|(_, tail)| tail.contains(':'))
}

/// What the node is, by its maker.
fn speaks(uevent: &str, descriptor: &[u8]) -> Option<Bus> {
    let (id, name) = (field(uevent, "HID_ID"), field(uevent, "HID_NAME"));
    if !id.split(':').nth(1)?.ends_with(LOGITECH) {
        return keychron::bus(id, name, field(uevent, "HID_UNIQ"), descriptor);
    }
    if child(field(uevent, "HID_PHYS")) { None } else { bus(descriptor, name) }
}

fn node(dir: &Path, dev: String) -> Option<Found> {
    let uevent = std::fs::read_to_string(dir.join("device/uevent")).ok()?;
    let descriptor = std::fs::read(dir.join("device/report_descriptor")).ok()?;
    let bus = speaks(&uevent, &descriptor)?;
    let device = std::fs::canonicalize(dir.join("device")).ok()?;
    let key = format!("{dev}:{}", device.file_name()?.to_string_lossy());
    Some(Found { key, dev, bus })
}

pub fn discover(class: &Path) -> Vec<Found> {
    let entries = std::fs::read_dir(class).into_iter().flatten().flatten();
    let mut found: Vec<Found> =
        entries.filter_map(|e| node(&e.path(), e.file_name().into_string().ok()?)).collect();
    found.sort_by(|a, b| a.key.cmp(&b.key));
    found
}
