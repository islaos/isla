//! The network classification and rates, the disk filter and order, and
//! the temperature EMA.

use std::time::{Duration, Instant};

use serde_json::json;

use super::super::cpu::ema;
use super::super::disks::{Disk, Mount, order, parse_mountinfo};
use super::super::network::{Class, Network, classify};
use super::*;

const HEADER: &str = "Inter-|   Receive\n face |bytes    packets\n";

fn net_dev(rows: &[(&str, u64, u64)]) -> String {
    let mut text = HEADER.to_owned();
    for (name, rx, tx) in rows {
        text += &format!("{name:>6}: {rx} 0 0 0 0 0 0 0 {tx} 0 0 0 0 0 0 0\n");
    }
    text
}

/// What /sys would say: `br0` a bridge, `tun0` a tun device.
fn facts(name: &str) -> (bool, bool) {
    (name == "br0", name == "tun0")
}

#[test]
fn interfaces_are_classified_from_their_name_and_sysfs_facts() {
    assert_eq!(classify("lo", false, false), Class::Loopback);
    assert_eq!(classify("enp4s0", false, false), Class::Kept);
    assert_eq!(classify("wlp0s20f0u9", false, false), Class::Kept);
    assert_eq!(classify("docker0", true, false), Class::Hidden);
    assert_eq!(classify("veth28e28fb", false, false), Class::Hidden);
    assert_eq!(classify("tailscale0", false, true), Class::Hidden);
}

#[test]
fn rates_sum_the_kept_interfaces_and_name_the_busiest() {
    let mut network = Network::default();
    let mut asked = 0;
    let mut sys = |name: &str| {
        asked += 1;
        facts(name)
    };
    let t0 = Instant::now();
    let rows =
        [("lo", 100, 100), ("eth0", 1000, 500), ("wlan0", 5000, 5000), ("br0", 0, 0), ("veth1", 10, 10)];
    assert_eq!(network.update(&net_dev(&rows), t0, &mut sys), None);
    // wlan0's counter went backwards: it counts 0 this time.
    let rows =
        [("lo", 900, 900), ("eth0", 3000, 900), ("wlan0", 4000, 5100), ("br0", 50, 50), ("veth1", 99, 99)];
    let rates = network.update(&net_dev(&rows), t0 + Duration::from_secs(2), &mut sys);
    assert_eq!(rates, Some(json!({ "iface": "eth0", "rx": 1000.0, "tx": 200.0, "hidden": 2 })));
    // Nothing moved: the interface with the most bytes in total.
    let rates = network.update(&net_dev(&rows), t0 + Duration::from_secs(3), &mut sys);
    assert_eq!(rates, Some(json!({ "iface": "wlan0", "rx": 0.0, "tx": 0.0, "hidden": 2 })));
    assert_eq!(asked, 5, "classified once while the set of names stays");
}

#[test]
fn a_new_interface_reclassifies_and_counts_from_its_next_reading() {
    let mut network = Network::default();
    let t0 = Instant::now();
    network.update(&net_dev(&[("eth0", 0, 0)]), t0, &mut facts);
    let rows = [("eth0", 10, 10), ("tun0", 9000, 9000)];
    let rates = network.update(&net_dev(&rows), t0 + Duration::from_secs(1), &mut facts);
    assert_eq!(rates, Some(json!({ "iface": "eth0", "rx": 10.0, "tx": 10.0, "hidden": 1 })));
    let rates = network.update(&net_dev(&[]), t0 + Duration::from_secs(2), &mut facts);
    assert_eq!(rates, Some(json!({ "iface": "", "rx": 0.0, "tx": 0.0, "hidden": 0 })));
}

#[test]
fn the_fixture_hides_bridges_and_veths() {
    let mut network = Network::default();
    let mut sys = |name: &str| (name.starts_with("br-") || name == "docker0", name == "tailscale0");
    let t0 = Instant::now();
    network.update(NET_DEV, t0, &mut sys);
    let rates = network.update(NET_DEV, t0 + Duration::from_secs(1), &mut sys).unwrap();
    assert_eq!(rates["iface"], json!("enp4s0"));
    // 13 bridges, docker0, 3 veths and tailscale0.
    assert_eq!(rates["hidden"], json!(18));
}

#[test]
fn disks_skip_boot_and_efi_and_keep_one_mount_per_device() {
    let text = "\
1 0 8:2 /nix/store /nix/store ro shared:1 - ext4 /dev/sda2 rw
2 0 8:2 / / rw shared:2 - ext4 /dev/sda2 rw
3 2 8:1 / /boot rw shared:3 - ext4 /dev/sda1 rw
4 2 8:4 / /boot/efi rw shared:4 - vfat /dev/sda4 rw
5 2 8:5 / /efi rw shared:5 - ext4 /dev/sda5 rw
6 2 8:6 / /bootstrap rw shared:6 - xfs /dev/sda6 rw
7 2 0:40 / /tmp rw shared:7 - tmpfs tmpfs rw
8 2 0:41 / /home rw shared:8 - btrfs /dev/sdb1 rw
";
    let paths: Vec<String> = parse_mountinfo(text).into_iter().map(|m: Mount| m.path).collect();
    assert_eq!(paths, ["/", "/bootstrap", "/home"]);
}

#[test]
fn disks_go_root_first_then_largest_and_at_most_four() {
    let disk = |mount: &str, total: u64| Disk { mount: mount.into(), used: 1, total };
    let mut disks =
        vec![disk("/data", 100), disk("/", 50), disk("/home", 300), disk("/a", 10), disk("/b", 20)];
    order(&mut disks);
    let mounts: Vec<&str> = disks.iter().map(|d| d.mount.as_str()).collect();
    assert_eq!(mounts, ["/", "/home", "/data", "/b"]);
}

#[test]
fn the_ema_moves_a_fifth_of_the_way_each_second() {
    // host config's cpu-temp-avg: ema += (avg - ema) / 5, once a second.
    assert!((ema(50.0, 60.0, 1.0) - 52.0).abs() < 1e-9);
    // Two half seconds make one second; no time, no move.
    assert!((ema(ema(50.0, 60.0, 0.5), 60.0, 0.5) - 52.0).abs() < 1e-9);
    assert_eq!(ema(50.0, 60.0, 0.0), 50.0);
    // Two seconds: two steps of a fifth.
    assert!((ema(50.0, 60.0, 2.0) - 53.6).abs() < 1e-9);
}
