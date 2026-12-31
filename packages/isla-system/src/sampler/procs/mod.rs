//! Top processes: `/proc/<pid>/stat` CPU time deltas and RSS, grouped by
//! cleaned name, kernel threads skipped.

mod parse;
mod table;

use std::collections::HashMap;
use std::fmt::Write as _;
use std::io::Read;

use serde_json::{Value, json};

#[cfg(test)]
pub use parse::Stat;
pub use parse::{clean_name, parse_stat};
pub use table::GpuUse;
use table::{Group, share};

const TOP: usize = 5;

/// A process across refreshes: its pid and start time, so a pid reused
/// between two refreshes is a new process, never a delta against the old.
type Key = (u32, u64);

#[derive(Default)]
pub struct Procs {
    before: HashMap<Key, u64>,
    after: HashMap<Key, u64>,
    groups: HashMap<String, Group>,
    total: Option<u64>,
    elapsed: u64,
    /// The GPU's use by pid, set before a refresh.
    pub used: HashMap<u32, GpuUse>,
    page: u64,
    line: String,
    path: String,
}

impl Procs {
    pub fn reset(&mut self) {
        self.total = None;
        self.before.clear();
        self.used.clear();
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
            group.pids += 1;
            if let Some(used) = self.used.get(&pid) {
                group.gpu.add(*used);
            }
        }
    }

    pub fn finish(&mut self, total: u64) -> Option<Value> {
        std::mem::swap(&mut self.before, &mut self.after);
        self.groups.retain(|_, group| group.pids > 0);
        self.elapsed = total.saturating_sub(self.total.replace(total)?);
        let elapsed = self.elapsed;
        let mut top: Vec<(&String, &Group)> = self.groups.iter().collect();
        top.sort_by(|(a_name, a), (b_name, b)| {
            b.ticks.cmp(&a.ticks).then(b.rss.cmp(&a.rss)).then_with(|| a_name.cmp(b_name))
        });
        let list = top.iter().take(TOP).map(
            |(name, group)| json!({ "name": name, "cpu": share(group.ticks, elapsed), "memory": group.rss }),
        );
        Some(Value::Array(list.collect()))
    }
}
