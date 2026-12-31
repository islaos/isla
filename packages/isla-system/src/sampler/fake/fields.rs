//! Fake mode's samples: each kind's field.

use std::time::Instant;

use serde_json::{Value, json};

use super::{Fake, GIB, Kinds, MIB, UPTIME, round1};

/// (name, cpu %, memory bytes).
const PROCESSES: [(&str, f64, f64); 4] = [
    ("chrome", 9.4, 3.2 * GIB),
    ("slack", 4.1, 1.1 * GIB),
    ("zed", 3.3, 820.0 * MIB),
    ("spotify", 1.2, 540.0 * MIB),
];

/// (name, pids, cpu %, memory, the GPU's share and memory when it uses it).
type Program = (&'static str, u32, f64, f64, Option<(f64, f64)>);

const PROGRAMS: [Program; 12] = [
    ("blender", 1, 9.4, 4.1 * GIB, Some((41.0, 1.6 * GIB))),
    ("chrome", 23, 7.2, 3.2 * GIB, Some((6.0, 420.0 * MIB))),
    ("rustc", 8, 6.5, 1.9 * GIB, None),
    ("slack", 6, 4.1, 1.1 * GIB, None),
    ("zed", 2, 3.3, 820.0 * MIB, Some((3.0, 260.0 * MIB))),
    ("Hyprland", 1, 1.9, 310.0 * MIB, Some((8.0, 510.0 * MIB))),
    ("quickshell", 1, 1.4, 390.0 * MIB, Some((4.0, 270.0 * MIB))),
    ("spotify", 7, 1.2, 540.0 * MIB, None),
    ("postgres", 9, 0.8, 680.0 * MIB, None),
    ("steamwebhelper", 6, 0.4, 750.0 * MIB, Some((0.0, 93.0 * MIB))),
    ("sunshine", 1, 0.2, 120.0 * MIB, Some((0.0, 136.0 * MIB))),
    ("Xwayland", 1, 0.0, 90.0 * MIB, Some((0.0, 3.0 * MIB))),
];

impl Fake {
    fn memory(&self) -> Value {
        json!({
            "used": ((19.6 + 0.1 * self.wave(6.0)) * GIB) as u64,
            "total": (31.0 * GIB) as u64,
            "swapUsed": 0,
            "swapTotal": (8.0 * GIB) as u64,
        })
    }

    /// Every kind's field.
    pub(super) fn fields(&self, now: Instant) -> Vec<(Kinds, &'static str, Value)> {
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
        vec![
            (Kinds::CPU, "cpu", self.cpu()),
            (Kinds::MEMORY, "memory", self.memory()),
            (Kinds::DISKS, "disks", disks),
            (Kinds::NETWORK, "network", network),
            (Kinds::GPU, "gpu", self.gpu_json()),
            (Kinds::SENSORS, "sensors", json!({ "nvme": 41.0 })),
            (Kinds::LOAD, "load", load),
            (Kinds::PROCESSES, "processes", self.processes()),
            (Kinds::PROCESS_TABLE, "processTable", self.table()),
            (Kinds::SENSORS, "fans", self.fans()),
        ]
    }

    fn processes(&self) -> Value {
        let list = PROCESSES.iter().enumerate().map(|(i, (name, cpu, memory))| {
            let cpu = round1(cpu + 0.3 * self.wave(i as f64));
            json!({ "name": name, "cpu": cpu, "memory": *memory as u64 })
        });
        Value::Array(list.collect())
    }

    fn table(&self) -> Value {
        let row = |(i, (name, pids, cpu, memory, gpu)): (usize, &Program)| {
            let wave = self.wave(i as f64);
            let gpu = gpu.filter(|_| self.gpu);
            json!({
                "name": name,
                "pids": pids,
                "cpu": round1((cpu + 0.3 * wave).max(0.0)),
                "memory": *memory as u64,
                "gpu": gpu.map(|(share, _)| if share > 0.0 { round1(share + wave) } else { 0.0 }),
                "gpuMemory": gpu.map(|(_, bytes)| bytes as u64),
            })
        };
        Value::Array(PROGRAMS.iter().enumerate().map(row).collect())
    }

    fn fans(&self) -> Value {
        let rpm = |base: f64, phase: f64| (base + 20.0 * self.wave(phase)).round() as u64;
        json!([{ "name": "fan1", "rpm": rpm(1180.0, 12.0) }, { "name": "fan2", "rpm": rpm(860.0, 13.0) }])
    }
}
