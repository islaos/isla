//! Process names, grouping, kernel threads and the top five.

use serde_json::{Value, json};

use super::super::procs::{Procs, clean_name};
use super::*;

pub(super) fn page() -> u64 {
    // SAFETY: sysconf has no preconditions.
    u64::try_from(unsafe { libc::sysconf(libc::_SC_PAGESIZE) }).unwrap()
}

/// A /proc/<pid>/stat line: `ticks` split over utime and stime.
pub(super) fn line(pid: u32, comm: &str, flags: u64, ticks: u64, rss: u64) -> String {
    let (utime, stime) = (ticks / 2, ticks - ticks / 2);
    format!(
        "{pid} ({comm}) S 1 {pid} {pid} 0 -1 {flags} 0 0 0 0 {utime} {stime} 0 0 20 0 1 0 100 1000 {rss} 0 0"
    )
}

pub(super) fn refresh(procs: &mut Procs, total: u64, lines: &[(u32, String)]) -> Option<Value> {
    procs.begin();
    for (pid, text) in lines {
        procs.add(*pid, text);
    }
    procs.finish(total)
}

#[test]
fn names_lose_the_nixos_wrapper() {
    assert_eq!(clean_name(".chrome-wrapped"), "chrome");
    assert_eq!(clean_name(".gvfsd-wrapped"), "gvfsd");
    // Cut by the kernel at 15 characters.
    assert_eq!(clean_name(".Hyprland-wrapp"), "Hyprland");
    assert_eq!(clean_name(".goa-daemon-wra"), "goa-daemon");
    assert_eq!(clean_name(".agent-browser-"), "agent-browser");
    // Not cut: 14 characters keep what looks like a cut suffix.
    assert_eq!(clean_name("firefox-wrappe"), "firefox-wrappe");
    assert_eq!(clean_name("bwrap"), "bwrap");
    assert_eq!(clean_name("kworker/0:1"), "kworker/0:1");
    assert_eq!(clean_name("."), ".");
    assert_eq!(clean_name("-wrapped"), "-wrapped");
}

#[test]
fn processes_group_by_name_and_count_from_their_second_reading() {
    let mut procs = Procs::default();
    let first = [
        (10, line(10, ".chrome-wrapped", 0, 1000, 100)),
        (11, line(11, "chrome", 0, 500, 50)),
        (20, line(20, "slack", 0, 300, 10)),
        (2, line(2, "kthreadd", 0x0020_0040, 0, 0)),
        (3, line(3, "kworker/0:1", 0x0420_8060, 9000, 0)),
    ];
    assert_eq!(refresh(&mut procs, 10_000, &first), None);
    let second = [
        (10, line(10, ".chrome-wrapped", 0, 1050, 100)),
        (11, line(11, "chrome", 0, 544, 50)),
        (20, line(20, "slack", 0, 341, 10)),
        (2, line(2, "kthreadd", 0x0020_0040, 0, 0)),
        (3, line(3, "kworker/0:1", 0x0420_8060, 9900, 0)),
        // New: its 5000 ticks are not this window's.
        (30, line(30, "zed", 0, 5000, 7)),
    ];
    let top = refresh(&mut procs, 11_000, &second).unwrap();
    let page = page();
    assert_eq!(
        top,
        json!([
            { "name": "chrome", "cpu": 9.4, "memory": 150 * page },
            { "name": "slack", "cpu": 4.1, "memory": 10 * page },
            { "name": "zed", "cpu": 0.0, "memory": 7 * page },
        ])
    );
}

#[test]
fn the_top_five_go_by_cpu_then_memory_then_name() {
    let mut procs = Procs::default();
    let names = ["a", "b", "c", "d", "e", "f", "g"];
    let first: Vec<(u32, String)> =
        names.iter().zip(1..).map(|(name, pid)| (pid, line(pid, name, 0, 100, 1))).collect();
    refresh(&mut procs, 1000, &first);
    // Deltas: a 0, b 20, c 10, d 10 (more memory), e 10, f 10, g 0.
    let deltas = [0, 20, 10, 10, 10, 10, 0];
    let memory = [9, 1, 1, 5, 1, 1, 9];
    let second: Vec<(u32, String)> = names
        .iter()
        .zip(1..)
        .zip(deltas.iter().zip(memory))
        .map(|((name, pid), (delta, rss))| (pid, line(pid, name, 0, 100 + delta, rss)))
        .collect();
    let top = refresh(&mut procs, 2000, &second).unwrap();
    let order: Vec<&str> = top.as_array().unwrap().iter().map(|p| p["name"].as_str().unwrap()).collect();
    assert_eq!(order, ["b", "d", "c", "e", "f"]);
}

#[test]
fn a_reused_pid_is_a_new_process() {
    let mut procs = Procs::default();
    refresh(&mut procs, 1000, &[(7, line(7, "old", 0, 10, 1))]);
    // Pid 7 again, started later: its 500 ticks are not this window's.
    let reborn = line(7, "new", 0, 500, 1).replace(" 100 1000 ", " 900 1000 ");
    let top = refresh(&mut procs, 2000, &[(7, reborn)]).unwrap();
    assert_eq!(top[0]["name"], json!("new"));
    assert_eq!(top[0]["cpu"], json!(0.0));
}

#[test]
fn fixture_lines_skip_the_kernel_thread() {
    let mut procs = Procs::default();
    let lines: Vec<(u32, String)> = PID_STAT
        .lines()
        .map(|text| (text.split(' ').next().unwrap().parse().unwrap(), text.to_owned()))
        .collect();
    refresh(&mut procs, 1000, &lines);
    let top = refresh(&mut procs, 2000, &lines).unwrap();
    let mut names: Vec<&str> = top.as_array().unwrap().iter().map(|p| p["name"].as_str().unwrap()).collect();
    names.sort_unstable();
    assert_eq!(names, ["goa-daemon", "gvfsd", "odd) (name x"]);
}
