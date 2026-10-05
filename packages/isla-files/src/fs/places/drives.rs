//! Drive places from udisks2: removable drives and non-system internal
//! ones that carry a file system, with names, icons and space.

use std::path::Path;

use anyhow::Result;
use serde_json::{Value, json};
use zbus::zvariant::OwnedObjectPath;

use super::udisks::{BLOCK, DRIVE, FILESYSTEM, Props, managed_objects, mount_points, prop, system_bus};
use crate::fs::sys;

/// Removable drives (and non-system internal ones) with a file system.
pub(super) fn drives() -> Result<Vec<Value>> {
    let conn = system_bus()?;
    let objects = managed_objects(&conn)?;
    let mut out = Vec::new();
    for (path, ifaces) in &objects {
        let (Some(block), Some(fs)) = (ifaces.get(BLOCK), ifaces.get(FILESYSTEM)) else { continue };
        if prop::<bool>(block, "HintIgnore").unwrap_or(false) {
            continue;
        }
        let drive_path: Option<OwnedObjectPath> = prop(block, "Drive");
        let drive = drive_path.as_ref().and_then(|d| objects.get(d)).and_then(|i| i.get(DRIVE));
        let removable = drive.is_some_and(|d| {
            prop::<bool>(d, "Removable").unwrap_or(false)
                || prop::<bool>(d, "MediaRemovable").unwrap_or(false)
        });
        let system = prop::<bool>(block, "HintSystem").unwrap_or(true);
        if !removable && system {
            continue;
        }
        out.push(drive_place(path.as_str(), block, fs, drive, removable));
    }
    // GetManagedObjects is a map: keep the sidebar stable.
    out.sort_by(|a, b| a["device"].as_str().cmp(&b["device"].as_str()));
    Ok(out)
}

/// The place of the file system `fs` on `block` (object `device`).
fn drive_place(device: &str, block: &Props, fs: &Props, drive: Option<&Props>, removable: bool) -> Value {
    let points = mount_points(fs);
    let mounted = points.first().cloned().unwrap_or_default();
    let size = prop::<u64>(block, "Size").unwrap_or(0);
    let name = drive_name(block, drive, size);
    let usb = drive.and_then(|d| prop::<String>(d, "ConnectionBus")).is_some_and(|bus| bus == "usb");
    let can_eject = drive.is_some_and(|d| {
        prop::<bool>(d, "Ejectable").unwrap_or(false) || prop::<bool>(d, "CanPowerOff").unwrap_or(false)
    });
    let (free, total) = if mounted.is_empty() { (0, size) } else { sys::space(Path::new(&mounted)) };
    json!({
        "name": name,
        "path": mounted,
        "icon": if usb { "usb" } else { "drive" },
        "kind": "drive",
        "device": device,
        "removable": removable,
        "mounted": !mounted.is_empty(),
        "canEject": can_eject,
        "free": free,
        "total": total,
    })
}

/// The file system label, else its hint, else the drive model and size.
fn drive_name(block: &Props, drive: Option<&Props>, size: u64) -> String {
    let label = prop::<String>(block, "IdLabel").filter(|l| !l.trim().is_empty());
    let hint = prop::<String>(block, "HintName").filter(|l| !l.trim().is_empty());
    label.or(hint).unwrap_or_else(|| {
        let model = drive
            .map(|d| {
                let vendor = prop::<String>(d, "Vendor").unwrap_or_default();
                let model = prop::<String>(d, "Model").unwrap_or_default();
                format!("{} {}", vendor.trim(), model.trim()).trim().to_owned()
            })
            .unwrap_or_default();
        let size = human_size(size);
        if model.is_empty() { format!("{size} Volume") } else { format!("{model} {size}") }
    })
}

fn human_size(bytes: u64) -> String {
    const UNITS: &[&str] = &["B", "kB", "MB", "GB", "TB"];
    let mut value = bytes as f64;
    let mut unit = 0;
    while value >= 1000.0 && unit + 1 < UNITS.len() {
        value /= 1000.0;
        unit += 1;
    }
    if value >= 10.0 || unit == 0 {
        format!("{value:.0} {}", UNITS[unit])
    } else {
        format!("{value:.1} {}", UNITS[unit])
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sizes() {
        assert_eq!(human_size(15_931_539_456), "16 GB");
        assert_eq!(human_size(1_500_000_000), "1.5 GB");
    }
}
