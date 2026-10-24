//! Network: `/proc/net/dev` rates summed over the real interfaces (no
//! loopback, bridges, veth, tun or tap), with the busiest one named.

use std::path::Path;
use std::time::Instant;

use serde_json::{Value, json};

use super::round1;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Class {
    Loopback,
    Hidden,
    Kept,
}

/// `bridge` and `tun` say whether `/sys/class/net/<name>/bridge` and
/// `.../tun_flags` exist.
pub fn classify(name: &str, bridge: bool, tun: bool) -> Class {
    if name == "lo" {
        Class::Loopback
    } else if bridge || tun || name.starts_with("veth") {
        Class::Hidden
    } else {
        Class::Kept
    }
}

/// The facts `classify` needs, from sysfs.
pub fn sys_facts(name: &str) -> (bool, bool) {
    let dir = Path::new("/sys/class/net").join(name);
    (dir.join("bridge").exists(), dir.join("tun_flags").exists())
}

/// (name, received bytes, sent bytes) per interface.
pub fn parse_net_dev(text: &str) -> impl Iterator<Item = (&str, u64, u64)> {
    text.lines().skip(2).filter_map(|line| {
        let (name, counters) = line.split_once(':')?;
        let mut fields = counters.split_ascii_whitespace();
        let rx = fields.next()?.parse().ok()?;
        let tx = fields.nth(7)?.parse().ok()?;
        Some((name.trim(), rx, tx))
    })
}

struct Iface {
    name: String,
    class: Class,
    rx: u64,
    tx: u64,
    /// Bytes this interval, 0 when a counter went backwards.
    moved: (u64, u64),
    seen: bool,
}

#[derive(Default)]
pub struct Network {
    ifaces: Vec<Iface>,
    at: Option<Instant>,
}

impl Network {
    pub fn reset(&mut self) {
        self.at = None;
    }

    /// Takes a reading; the `network` field, or None for the first reading
    /// after a reset (the baseline). `facts` is `sys_facts` but for tests,
    /// asked only when the set of interfaces changed.
    pub fn update(
        &mut self,
        text: &str,
        now: Instant,
        facts: &mut dyn FnMut(&str) -> (bool, bool),
    ) -> Option<Value> {
        let seconds = self.at.map(|at| now.saturating_duration_since(at).as_secs_f64());
        self.at = Some(now);
        let mut changed = self.read(text);
        let count = self.ifaces.len();
        self.ifaces.retain(|iface| iface.seen);
        changed |= count != self.ifaces.len();
        if changed {
            for iface in &mut self.ifaces {
                let (bridge, tun) = facts(&iface.name);
                iface.class = classify(&iface.name, bridge, tun);
            }
        }
        let seconds = seconds.filter(|s| *s > 0.0)?;
        Some(self.rates(seconds))
    }

    /// Updates the counters; true when a new interface appeared.
    fn read(&mut self, text: &str) -> bool {
        for iface in &mut self.ifaces {
            iface.seen = false;
            iface.moved = (0, 0);
        }
        let mut changed = false;
        for (name, rx, tx) in parse_net_dev(text) {
            if let Some(iface) = self.ifaces.iter_mut().find(|iface| iface.name == name) {
                if rx >= iface.rx && tx >= iface.tx {
                    iface.moved = (rx - iface.rx, tx - iface.tx);
                }
                (iface.rx, iface.tx, iface.seen) = (rx, tx, true);
            } else {
                changed = true;
                let name = name.to_owned();
                self.ifaces.push(Iface { name, class: Class::Hidden, rx, tx, moved: (0, 0), seen: true });
            }
        }
        changed
    }

    fn rates(&self, seconds: f64) -> Value {
        let kept = || self.ifaces.iter().filter(|iface| iface.class == Class::Kept);
        let (rx, tx) = kept().fold((0, 0), |(rx, tx), iface| (rx + iface.moved.0, tx + iface.moved.1));
        let busiest = kept()
            .filter(|iface| iface.moved.0 + iface.moved.1 > 0)
            .max_by_key(|iface| iface.moved.0 + iface.moved.1)
            .or_else(|| kept().max_by_key(|iface| iface.rx + iface.tx));
        let hidden = self.ifaces.iter().filter(|iface| iface.class == Class::Hidden).count();
        json!({
            "iface": busiest.map_or("", |iface| iface.name.as_str()),
            "rx": round1(rx as f64 / seconds),
            "tx": round1(tx as f64 / seconds),
            "hidden": hidden,
        })
    }
}
