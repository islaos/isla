//! Only the bus of a connected screen is ever one to open.

use std::fs;
use std::os::unix::fs::symlink;
use std::path::{Path, PathBuf};

use super::super::sysfs::{edid_of, manufacturer};

fn edid(serial: u8) -> [u8; 128] {
    let mut block = [0; 128];
    block[8..10].copy_from_slice(&[0x05, 0xe3]);
    block[12] = serial;
    block
}

fn connector(sys: &Path, name: &str, status: &str, serial: u8) -> PathBuf {
    let dir = sys.join("class/drm").join(name);
    fs::create_dir_all(&dir).unwrap();
    fs::write(dir.join("status"), status).unwrap();
    fs::write(dir.join("edid"), edid(serial)).unwrap();
    dir
}

fn adapter(sys: &Path, device: &str, bus: &str) {
    let dir = sys.join("devices").join(device).join(bus);
    fs::create_dir_all(&dir).unwrap();
    fs::create_dir_all(sys.join("bus/i2c/devices")).unwrap();
    symlink(dir, sys.join("bus/i2c/devices").join(bus)).unwrap();
}

/// A linked card (card1) and one without links (card2), plus SMBus.
fn machine(test: &str) -> PathBuf {
    let sys = std::env::temp_dir().join(format!("isla-monitors-{test}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&sys);
    let linked = connector(&sys, "card1-DP-1", "connected\n", 1);
    symlink("../../../i2c-16", linked.join("ddc")).unwrap();
    let off = connector(&sys, "card1-DP-2", "disconnected\n", 2);
    symlink("../../../i2c-11", off.join("ddc")).unwrap();
    connector(&sys, "card2-DP-3", "connected\n", 3);
    adapter(&sys, "smbus", "i2c-0");
    adapter(&sys, "nvidia", "i2c-20");
    fs::create_dir_all(sys.join("class/drm/card2")).unwrap();
    symlink(sys.join("devices/nvidia"), sys.join("class/drm/card2/device")).unwrap();
    sys
}

fn untouched() -> Option<[u8; 128]> {
    panic!("a bus that is not a screen's was read")
}

#[test]
fn a_linked_bus_needs_a_connected_screen() {
    let sys = machine("linked");
    assert_eq!(edid_of(&sys, 16, untouched), Some(edid(1).to_vec()));
    assert_eq!(edid_of(&sys, 11, untouched), None);
    assert_eq!(edid_of(&sys, 0, untouched), None, "SMBus");
    assert_eq!(edid_of(&sys, 99, untouched), None);
    fs::remove_dir_all(sys).unwrap();
}

#[test]
fn without_links_the_gpus_own_bus_answers_its_edid() {
    let sys = machine("edid");
    assert_eq!(edid_of(&sys, 20, || Some(edid(3))), Some(edid(3).to_vec()));
    assert_eq!(edid_of(&sys, 20, || Some(edid(9))), None);
    assert_eq!(edid_of(&sys, 20, || None), None);
    fs::remove_dir_all(sys).unwrap();
}

#[test]
fn the_manufacturer_is_three_letters() {
    assert_eq!(manufacturer(&edid(0)).as_deref(), Some("AOC"));
    assert_eq!(manufacturer(&[0; 128]), None);
}
