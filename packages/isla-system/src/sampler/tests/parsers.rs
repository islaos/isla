//! The parsers on their fixtures, and the CPU usage delta math.

use serde_json::json;

use super::super::cpu::{self, Times};
use super::super::disks::{Mount, parse_mountinfo, unescape};
use super::super::memory::{self, Load, Meminfo};
use super::super::network::parse_net_dev;
use super::super::procs::{Stat, parse_stat};
use super::*;

#[test]
fn proc_stat_gives_the_aggregate_then_every_core() {
    let mut times = Vec::new();
    cpu::parse_stat(STAT, &mut times);
    assert_eq!(times.len(), 21);
    // user..steal summed; busy leaves out idle and iowait.
    assert_eq!(times[0], Times { busy: 44_075_877, total: 408_559_733 });
    assert_eq!(cpu::count_cores(STAT), 20);
    assert_eq!(cpu::total_jiffies(STAT), 408_559_733);
}

#[test]
fn cpu_usage_is_the_busy_share_between_two_readings() {
    // The second reading adds 30 jiffies of guest, already counted in user.
    let before = "cpu  100 0 100 700 100 0 0 0 0 0\ncpu0 50 0 50 400 0 0 0 0 0 0\n";
    let after = "cpu  200 0 150 1200 150 0 0 0 30 0\ncpu0 150 0 50 400 0 0 0 0 30 0\n";
    let (mut a, mut b) = (Vec::new(), Vec::new());
    cpu::parse_stat(before, &mut a);
    cpu::parse_stat(after, &mut b);
    // 150 busy of 700.
    assert!((cpu::usage(a[0], b[0]) - 150.0 * 100.0 / 700.0).abs() < 1e-9);
    assert_eq!(cpu::usage(a[1], b[1]), 100.0);
    assert_eq!(cpu::usage(a[0], a[0]), 0.0);
}

#[test]
fn meminfo_gives_used_and_swap_in_bytes() {
    let info = memory::parse_meminfo(MEMINFO);
    let expected =
        Meminfo { total: 65_604_284, available: 41_123_580, swap_total: 16_400_892, swap_free: 13_823_296 };
    assert_eq!(info, expected);
    let value = memory::memory_json(info);
    assert_eq!(value["used"], json!((65_604_284u64 - 41_123_580) * 1024));
    assert_eq!(value["total"], json!(65_604_284u64 * 1024));
    assert_eq!(value["swapUsed"], json!((16_400_892u64 - 13_823_296) * 1024));
    assert_eq!(value["swapTotal"], json!(16_400_892u64 * 1024));
}

#[test]
fn loadavg_and_uptime() {
    let load = memory::parse_load(LOADAVG, UPTIME);
    assert_eq!(load, Load { one: 13.95, five: 13.43, fifteen: 9.89, uptime: 201_235 });
    let value = memory::load_json(load);
    assert_eq!(value["five"], json!(13.4));
    assert_eq!(value["uptime"], json!(201_235));
}

#[test]
fn net_dev_gives_every_interface_with_its_bytes() {
    let ifaces: Vec<(&str, u64, u64)> = parse_net_dev(NET_DEV).collect();
    assert_eq!(ifaces.len(), NET_DEV.lines().count() - 2);
    assert_eq!(ifaces[0], ("lo", 13_790_816_935, 13_790_816_935));
    assert!(ifaces.contains(&("enp4s0", 52_337_560_522, 14_514_609_172)));
    assert!(ifaces.contains(&("wlp0s20f0u9", 106_723_234, 23_243_250)));
}

#[test]
fn mountinfo_keeps_the_real_mounts_once() {
    let mounts = parse_mountinfo(MOUNTINFO);
    let mount = |device: &str, path: &str| Mount { device: device.into(), path: path.into() };
    // /nix/store is the root's device bound again; /boot is vfat; the USB
    // disk under /run/media is removable media.
    assert_eq!(mounts, [mount("8:2", "/")]);
}

#[test]
fn mount_points_are_unescaped() {
    assert_eq!(unescape(r"/mnt/my\040disk"), "/mnt/my disk");
    assert_eq!(unescape(r"/a\134b"), r"/a\b");
    assert_eq!(unescape(r"/odd\04"), r"/odd\04");
}

#[test]
fn pid_stat_takes_comm_between_the_first_and_last_parenthesis() {
    let lines: Vec<&str> = PID_STAT.lines().collect();
    let odd = parse_stat(lines[0]).unwrap();
    assert_eq!(odd, Stat { comm: "odd) (name x", kthread: false, ticks: 0, start: 20_125_760, rss: 1009 });
    let kthreadd = parse_stat(lines[1]).unwrap();
    assert_eq!(kthreadd.comm, "kthreadd");
    assert!(kthreadd.kthread);
    let gvfsd = parse_stat(lines[2]).unwrap();
    assert_eq!(gvfsd, Stat { comm: ".gvfsd-wrapped", kthread: false, ticks: 4, start: 15_001, rss: 2099 });
    let goa = parse_stat(lines[3]).unwrap();
    let goa_ticks = 13_769 + 829;
    assert_eq!(
        goa,
        Stat { comm: ".goa-daemon-wra", kthread: false, ticks: goa_ticks, start: 15_550, rss: 179_916 }
    );
    assert_eq!(parse_stat("12 (cut"), None);
}
