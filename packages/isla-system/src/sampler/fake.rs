//! Fake mode (`ISLA_SYSTEM_FAKE=1`): a synthetic machine whose numbers move
//! on a deterministic wave each sample; nothing of the host is read.

use std::time::Instant;

use serde_json::{Map, Value, json};

use super::{Kinds, World, round1};

const GIB: f64 = 1024.0 * 1024.0 * 1024.0;
const MIB: f64 = 1024.0 * 1024.0;
const CORES: usize = 20;
/// 3 days 4 hours.
const UPTIME: u64 = (3 * 24 + 4) * 3600;
pub const GPU_NAME: &str = "NVIDIA GeForce RTX 3060 Ti";
/// (name, cpu %, memory bytes).
const PROCESSES: [(&str, f64, f64); 4] = [
    ("chrome", 9.4, 3.2 * GIB),
    ("slack", 4.1, 1.1 * GIB),
    ("zed", 3.3, 820.0 * MIB),
    ("spotify", 1.2, 540.0 * MIB),
];

pub struct Fake {
    started: Instant,
    tick: u32,
}

impl Fake {
    pub fn new(started: Instant) -> Fake {
        Fake { started, tick: 0 }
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
        })
    }

    fn processes(&self) -> Value {
        let list = PROCESSES.iter().enumerate().map(|(i, (name, cpu, memory))| {
            let cpu = round1(cpu + 0.3 * self.wave(i as f64));
            json!({ "name": name, "cpu": cpu, "memory": *memory as u64 })
        });
        Value::Array(list.collect())
    }
}

impl World for Fake {
    fn cores(&mut self) -> usize {
        CORES
    }

    fn gpu(&mut self) -> Option<String> {
        Some(GPU_NAME.to_owned())
    }

    fn baseline(&mut self, _kinds: Kinds, _now: Instant) {}

    fn sample(&mut self, kinds: Kinds, now: Instant, out: &mut Map<String, Value>) {
        self.tick = self.tick.wrapping_add(1);
        let memory = json!({
            "used": ((19.6 + 0.1 * self.wave(6.0)) * GIB) as u64,
            "total": (31.0 * GIB) as u64,
            "swapUsed": 0,
            "swapTotal": (8.0 * GIB) as u64,
        });
        let disks = json!([
            { "mount": "/", "used": 412u64 << 30, "total": 931u64 << 30 },
            { "mount": "/home", "used": 1331u64 << 30, "total": 1843u64 << 30 },
        ]);
        // 7.9 Mb/s down and 0.4 Mb/s up, in bytes per second.
        let network = json!({
            "iface": "enp6s0",
            "rx": round1(7.9e6 / 8.0 * (1.0 + 0.05 * self.wave(7.0))),
            "tx": round1(0.4e6 / 8.0 * (1.0 + 0.05 * self.wave(8.0))),
            "hidden": 14,
        });
        let uptime = UPTIME + now.saturating_duration_since(self.started).as_secs();
        let load = json!({ "one": round1(1.2 + 0.1 * self.wave(9.0)), "five": 0.9, "fifteen": 0.7, "uptime": uptime });
        let fields = [
            (Kinds::CPU, "cpu", self.cpu()),
            (Kinds::MEMORY, "memory", memory),
            (Kinds::DISKS, "disks", disks),
            (Kinds::NETWORK, "network", network),
            (Kinds::GPU, "gpu", self.gpu_json()),
            (Kinds::SENSORS, "sensors", json!({ "nvme": 41.0 })),
            (Kinds::LOAD, "load", load),
            (Kinds::PROCESSES, "processes", self.processes()),
        ];
        for (kind, name, value) in fields {
            if kinds.has(kind) {
                out.insert(name.into(), value);
            }
        }
    }

    fn reset(&mut self) {}
}
