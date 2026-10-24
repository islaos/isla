//! Top processes: `/proc/<pid>/stat` CPU time deltas and RSS, grouped by
//! cleaned name, kernel threads skipped.

use std::collections::HashMap;
use std::fmt::Write as _;
use std::io::Read;

use serde_json::{Value, json};

use super::round1;

/// PF_KTHREAD in the `flags` field.
const KTHREAD: u64 = 0x0020_0000;
const TOP: usize = 5;
const WRAPPED: &str = "-wrapped";
/// TASK_COMM_LEN minus its terminator: the kernel cuts longer names.
const COMM_LEN: usize = 15;

/// The fields of one `/proc/<pid>/stat` line the glance needs.
#[derive(Debug, PartialEq, Eq)]
pub struct Stat<'a> {
    pub comm: &'a str,
    pub kthread: bool,
    /// utime + stime, in jiffies.
    pub ticks: u64,
    /// When it started, in jiffies after boot: with the pid, the process.
    pub start: u64,
    /// Resident pages.
    pub rss: u64,
}

/// `comm` sits between the first `(` and the last `)`, and may hold either.
pub fn parse_stat(line: &str) -> Option<Stat<'_>> {
    let open = line.find('(')?;
    let close = line.rfind(')')?;
    let comm = line.get(open + 1..close)?;
    // Fields from the third (`state`) on: flags is the 9th, utime and
    // stime the 14th and 15th, starttime the 22nd, rss the 24th.
    let mut fields = line.get(close + 1..)?.split_ascii_whitespace().map(|v| v.parse::<u64>().ok());
    let flags = fields.nth(6)??;
    let ticks = fields.nth(4)?? + fields.next()??;
    let start = fields.nth(6)??;
    let rss = fields.nth(1)??;
    Some(Stat { comm, kthread: flags & KTHREAD != 0, ticks, start, rss })
}

/// A leading `.` and a trailing `-wrapped` dropped (NixOS wrappers), the
/// latter also when the kernel cut it (`-wrappe`, `-wrapp`, ... ending a
/// 15 character comm).
pub fn clean_name(comm: &str) -> &str {
    let name = comm.strip_prefix('.').unwrap_or(comm);
    let cut = if let Some(stripped) = name.strip_suffix(WRAPPED) {
        stripped
    } else if comm.len() == COMM_LEN {
        (1..WRAPPED.len()).rev().find_map(|n| name.strip_suffix(&WRAPPED[..n])).unwrap_or(name)
    } else {
        name
    };
    if cut.is_empty() { comm } else { cut }
}

#[derive(Default)]
struct Group {
    ticks: u64,
    rss: u64,
    seen: bool,
}

/// A process across refreshes: its pid and start time, so a pid reused
/// between two refreshes is a new process, never a delta against the old.
type Key = (u32, u64);

#[derive(Default)]
pub struct Procs {
    before: HashMap<Key, u64>,
    after: HashMap<Key, u64>,
    groups: HashMap<String, Group>,
    total: Option<u64>,
    page: u64,
    line: String,
    path: String,
}

impl Procs {
    pub fn reset(&mut self) {
        self.total = None;
        self.before.clear();
    }

    /// Reads every process; the `processes` field, or None for the first
    /// reading after a reset. `total` is /proc/stat's total jiffies now.
    pub fn refresh(&mut self, total: u64) -> Option<Value> {
        self.begin();
        for entry in std::fs::read_dir("/proc").ok()?.flatten() {
            let Some(pid) = entry.file_name().to_str().and_then(|name| name.parse::<u32>().ok()) else {
                continue;
            };
            self.path.clear();
            let _ = write!(self.path, "/proc/{pid}/stat");
            self.line.clear();
            let read =
                std::fs::File::open(&self.path).and_then(|mut file| file.read_to_string(&mut self.line));
            if read.is_ok() {
                let line = std::mem::take(&mut self.line);
                self.add(pid, &line);
                self.line = line;
            }
        }
        self.finish(total)
    }

    pub fn begin(&mut self) {
        if self.page == 0 {
            // SAFETY: sysconf has no preconditions.
            self.page = u64::try_from(unsafe { libc::sysconf(libc::_SC_PAGESIZE) }).unwrap_or(4096);
        }
        self.after.clear();
        for group in self.groups.values_mut() {
            *group = Group::default();
        }
    }

    /// One process; a pid seen for the first time counts from the next
    /// refresh.
    pub fn add(&mut self, pid: u32, line: &str) {
        let Some(stat) = parse_stat(line) else { return };
        if stat.kthread {
            return;
        }
        let key = (pid, stat.start);
        let ticks = self.before.get(&key).map_or(0, |before| stat.ticks.saturating_sub(*before));
        self.after.insert(key, stat.ticks);
        let name = clean_name(stat.comm);
        if !self.groups.contains_key(name) {
            self.groups.insert(name.to_owned(), Group::default());
        }
        if let Some(group) = self.groups.get_mut(name) {
            group.ticks += ticks;
            group.rss += stat.rss * self.page;
            group.seen = true;
        }
    }

    pub fn finish(&mut self, total: u64) -> Option<Value> {
        std::mem::swap(&mut self.before, &mut self.after);
        self.groups.retain(|_, group| group.seen);
        let elapsed = total.saturating_sub(self.total.replace(total)?);
        let mut top: Vec<(&String, &Group)> = self.groups.iter().collect();
        top.sort_by(|(a_name, a), (b_name, b)| {
            b.ticks.cmp(&a.ticks).then(b.rss.cmp(&a.rss)).then_with(|| a_name.cmp(b_name))
        });
        let share = |ticks: u64| if elapsed == 0 { 0.0 } else { ticks as f64 * 100.0 / elapsed as f64 };
        let list = top.iter().take(TOP).map(
            |(name, group)| json!({ "name": name, "cpu": round1(share(group.ticks)), "memory": group.rss }),
        );
        Some(Value::Array(list.collect()))
    }
}
