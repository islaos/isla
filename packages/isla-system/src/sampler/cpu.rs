//! CPU: usage from `/proc/stat` deltas, the mean `scaling_cur_freq`, and
//! coretemp's mean core temperature smoothed by host config's EMA.

use std::fs;
use std::time::Instant;

use serde_json::{Value, json};

use super::round1;
use super::sysfs::{self, Kept};

/// One `cpu` line of /proc/stat, in jiffies.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Times {
    pub busy: u64,
    pub total: u64,
}

/// The `cpu` lines of /proc/stat into `out`: the aggregate first, then
/// every `cpuN` in order.
pub fn parse_stat(text: &str, out: &mut Vec<Times>) {
    out.clear();
    out.extend(text.lines().take_while(|line| line.starts_with("cpu")).map(line_times));
}

/// Guest time is already in user and nice, so the total stops at steal.
fn line_times(line: &str) -> Times {
    let mut fields = line.split_ascii_whitespace().skip(1).map(|f| f.parse::<u64>().unwrap_or(0));
    let mut values = [0u64; 8];
    for value in &mut values {
        *value = fields.next().unwrap_or(0);
    }
    let total: u64 = values.iter().sum();
    Times { busy: total - values[3] - values[4], total }
}

/// The aggregate line's total jiffies.
pub fn total_jiffies(text: &str) -> u64 {
    text.lines().next().filter(|line| line.starts_with("cpu ")).map_or(0, |line| line_times(line).total)
}

/// Logical CPUs: the `cpuN` lines.
pub fn count_cores(text: &str) -> usize {
    text.lines().filter(|line| line.starts_with("cpu") && !line.starts_with("cpu ")).count()
}

/// Busy share between two readings, 0..100.
pub fn usage(before: Times, after: Times) -> f64 {
    let total = after.total.saturating_sub(before.total);
    if total == 0 {
        return 0.0;
    }
    let busy = after.busy.saturating_sub(before.busy).min(total);
    busy as f64 * 100.0 / total as f64
}

/// `cpu-temp-avg`'s EMA (a fifth of the gap each second) over `seconds`.
pub fn ema(ema: f64, reading: f64, seconds: f64) -> f64 {
    ema + (reading - ema) * (1.0 - 0.8f64.powf(seconds))
}

#[derive(Default)]
pub struct Cpu {
    before: Vec<Times>,
    after: Vec<Times>,
    /// Opened at the first sample: (scaling_cur_freq files, coretemp cores).
    files: Option<(Vec<Kept>, Vec<Kept>)>,
    smoothed: Option<(f64, Instant)>,
}

impl Cpu {
    pub fn baseline(&mut self, stat: &str) {
        parse_stat(stat, &mut self.before);
    }

    /// Unwatched: the next watch takes a fresh usage baseline. The smoothed
    /// temperature stays: the EMA weighs the gap since it (`1 - 0.8^dt`),
    /// so after a long idle it follows the raw reading anyway, and a view
    /// closing and another opening keeps it smooth.
    pub fn reset(&mut self) {
        self.before.clear();
    }

    pub fn sample(&mut self, stat: &str, now: Instant) -> Value {
        parse_stat(stat, &mut self.after);
        if self.before.len() != self.after.len() {
            self.before.clone_from(&self.after);
        }
        let pairs = self.before.iter().zip(&self.after);
        let mut usages = pairs.map(|(before, after)| round1(usage(*before, *after)));
        let total = usages.next().unwrap_or(0.0);
        let cores: Vec<f64> = usages.collect();
        std::mem::swap(&mut self.before, &mut self.after);
        let (freqs, temps) = self.files.get_or_insert_with(open_files);
        let mhz = mean(freqs.iter_mut().filter_map(Kept::number)).map(|khz| (khz / 1000.0).round() as u64);
        let temp = mean(temps.iter_mut().filter_map(sysfs::celsius)).map(|reading| {
            let value = match self.smoothed {
                Some((value, at)) => ema(value, reading, now.saturating_duration_since(at).as_secs_f64()),
                None => reading,
            };
            self.smoothed = Some((value, now));
            round1(value)
        });
        json!({ "usage": total, "cores": cores, "mhz": mhz, "temp": temp })
    }
}

fn mean(values: impl Iterator<Item = f64>) -> Option<f64> {
    let (sum, count) = values.fold((0.0, 0u32), |(sum, count), value| (sum + value, count + 1));
    (count > 0).then(|| sum / f64::from(count))
}

fn open_files() -> (Vec<Kept>, Vec<Kept>) {
    let mut cpus: Vec<String> = fs::read_dir("/sys/devices/system/cpu")
        .map(|dir| dir.flatten().filter_map(|entry| entry.file_name().into_string().ok()).collect())
        .unwrap_or_default();
    cpus.retain(|name| {
        name.strip_prefix("cpu").is_some_and(|n| !n.is_empty() && n.bytes().all(|b| b.is_ascii_digit()))
    });
    cpus.sort();
    let freqs = cpus
        .iter()
        .filter_map(|cpu| Kept::open(format!("/sys/devices/system/cpu/{cpu}/cpufreq/scaling_cur_freq")))
        .collect();
    // Every coretemp hwmon (one per package), as cpu-temp-avg reads them.
    let temps = sysfs::hwmons("coretemp")
        .iter()
        .flat_map(|dir| sysfs::temp_inputs(dir, |label| label.starts_with("Core")))
        .collect();
    (freqs, temps)
}
