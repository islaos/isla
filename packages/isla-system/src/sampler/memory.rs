//! Memory from `/proc/meminfo`, and load from `/proc/loadavg` and
//! `/proc/uptime`.

use serde_json::{Value, json};

use super::round1;

/// The /proc/meminfo lines the glance needs, in kB.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Meminfo {
    pub total: u64,
    pub available: u64,
    pub swap_total: u64,
    pub swap_free: u64,
}

pub fn parse_meminfo(text: &str) -> Meminfo {
    let mut info = Meminfo::default();
    for line in text.lines() {
        let Some((key, rest)) = line.split_once(':') else { continue };
        let slot = match key {
            "MemTotal" => &mut info.total,
            "MemAvailable" => &mut info.available,
            "SwapTotal" => &mut info.swap_total,
            "SwapFree" => &mut info.swap_free,
            _ => continue,
        };
        *slot = rest.split_ascii_whitespace().next().and_then(|kb| kb.parse().ok()).unwrap_or(0);
    }
    info
}

/// The `memory` field, in bytes.
pub fn memory_json(info: Meminfo) -> Value {
    json!({
        "used": info.total.saturating_sub(info.available) * 1024,
        "total": info.total * 1024,
        "swapUsed": info.swap_total.saturating_sub(info.swap_free) * 1024,
        "swapTotal": info.swap_total * 1024,
    })
}

/// Load averages and uptime in whole seconds.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Load {
    pub one: f64,
    pub five: f64,
    pub fifteen: f64,
    pub uptime: u64,
}

pub fn parse_load(loadavg: &str, uptime: &str) -> Load {
    let mut averages = loadavg.split_ascii_whitespace().map(|v| v.parse().unwrap_or(0.0));
    let mut next = || averages.next().unwrap_or(0.0);
    let (one, five, fifteen) = (next(), next(), next());
    let seconds: f64 = uptime.split_ascii_whitespace().next().and_then(|v| v.parse().ok()).unwrap_or(0.0);
    Load { one, five, fifteen, uptime: seconds as u64 }
}

pub fn load_json(load: Load) -> Value {
    json!({
        "one": round1(load.one),
        "five": round1(load.five),
        "fifteen": round1(load.fifteen),
        "uptime": load.uptime,
    })
}
