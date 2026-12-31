//! Fake mode (`ISLA_SYSTEM_FAKE=1`): a synthetic machine whose numbers move
//! on a deterministic wave each sample; nothing of the host is read.

use std::time::Instant;

use serde_json::{Map, Value, json};

use super::{Kinds, World, round1};

mod fields;

const GIB: f64 = 1024.0 * 1024.0 * 1024.0;
const MIB: f64 = 1024.0 * 1024.0;
const CORES: usize = 20;
/// 3 days 4 hours.
const UPTIME: u64 = (3 * 24 + 4) * 3600;
pub const GPU_NAME: &str = "NVIDIA GeForce RTX 3060 Ti";
pub struct Fake {
    started: Instant,
    tick: u32,
    /// Whether the GPU was asked for: never when hidden.
    gpu: bool,
}

impl Fake {
    pub fn new(started: Instant) -> Fake {
        Fake { started, tick: 0, gpu: false }
    }

    /// -1..1, a different phase per use.
    fn wave(&self, phase: f64) -> f64 {
        (f64::from(self.tick) * 0.7 + phase).sin()
    }

    fn cpu(&self) -> Value {
        let usage = (13.0 + 5.0 * self.wave(0.0)).clamp(8.0, 20.0);
        let cores: Vec<f64> = (0..CORES)
            .map(|core| round1((usage + 7.0 * self.wave(core as f64 * 1.3)).clamp(0.0, 100.0)))
            .collect();
        json!({
            "usage": round1(usage),
            "cores": cores,
            "mhz": (4200.0 + 40.0 * self.wave(2.0)).round() as u64,
            "temp": round1(54.0 + self.wave(3.0)),
        })
    }

    fn gpu_json(&self) -> Value {
        json!({
            "usage": (56.0 + 3.0 * self.wave(4.0)).round() as u64,
            "temp": 61,
            "memUsed": (3.1 * GIB) as u64,
            "memTotal": (8.0 * GIB) as u64,
            "power": round1(118.0 + 2.0 * self.wave(5.0)),
            "powerLimit": 200.0,
            "clock": (1800.0 + 30.0 * self.wave(10.0)).round() as u64,
            "fan": (42.0 + 2.0 * self.wave(11.0)).round() as u64,
        })
    }
}

impl World for Fake {
    fn cores(&mut self) -> usize {
        CORES
    }

    fn gpu(&mut self) -> Option<String> {
        self.gpu = true;
        Some(GPU_NAME.to_owned())
    }

    fn baseline(&mut self, _added: Kinds, _old: Kinds, _now: Instant) {}

    fn sample(&mut self, kinds: Kinds, now: Instant, out: &mut Map<String, Value>) {
        self.tick = self.tick.wrapping_add(1);
        for (kind, name, value) in self.fields(now) {
            if kinds.has(kind) {
                out.insert(name.into(), value);
            }
        }
    }

    fn reset(&mut self) {}
}
