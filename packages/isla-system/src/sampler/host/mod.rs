//! The real world: the host's `/proc` and `/sys` files, opened at first use
//! and kept, read only for the kinds a sample asks for.

use std::time::Instant;

use serde_json::{Map, Value};

use super::cpu::{self, Cpu};
use super::disks::Disks;
use super::memory;
use super::network::{self, Network};
use super::nvml::Nvml;
use super::procs::Procs;
use super::sysfs::{Kept, kept};
use super::{Kinds, World};

mod processes;
mod sensors;

#[derive(Default)]
pub struct Host {
    stat: Option<Kept>,
    meminfo: Option<Kept>,
    loadavg: Option<Kept>,
    uptime: Option<Kept>,
    net_dev: Option<Kept>,
    nvme: Option<Vec<Kept>>,
    fans: Option<Vec<sensors::Fan>>,
    cores: Option<usize>,
    cpu: Cpu,
    disks: Disks,
    network: Network,
    nvml: Option<Nvml>,
    procs: Procs,
}

impl World for Host {
    fn cores(&mut self) -> usize {
        if self.cores.is_none() {
            self.cores = kept(&mut self.stat, "/proc/stat").and_then(Kept::read).map(cpu::count_cores);
        }
        self.cores.unwrap_or(0)
    }

    fn gpu(&mut self) -> Option<String> {
        self.nvml = Nvml::load();
        self.nvml.as_ref().map(|nvml| nvml.name.clone())
    }

    fn baseline(&mut self, added: Kinds, old: Kinds, now: Instant) {
        if added.has(Kinds::CPU)
            && let Some(stat) = kept(&mut self.stat, "/proc/stat").and_then(Kept::read)
        {
            self.cpu.baseline(stat);
        }
        self.processes_baseline(added, old);
        if added.has(Kinds::NETWORK) {
            self.network.reset();
            if let Some(text) = kept(&mut self.net_dev, "/proc/net/dev").and_then(Kept::read) {
                self.network.update(text, now, &mut network::sys_facts);
            }
        }
    }

    fn sample(&mut self, kinds: Kinds, now: Instant, out: &mut Map<String, Value>) {
        if kinds.has(Kinds::CPU) {
            let stat = kept(&mut self.stat, "/proc/stat").and_then(Kept::read).unwrap_or("");
            out.insert("cpu".into(), self.cpu.sample(stat, now));
        }
        if kinds.has(Kinds::ANY_PROCESSES) {
            self.processes(kinds, out);
        }
        if kinds.has(Kinds::MEMORY) {
            let text = kept(&mut self.meminfo, "/proc/meminfo").and_then(Kept::read).unwrap_or("");
            out.insert("memory".into(), memory::memory_json(memory::parse_meminfo(text)));
        }
        if kinds.has(Kinds::DISKS) {
            out.insert("disks".into(), self.disks.sample(now));
        }
        if kinds.has(Kinds::NETWORK) {
            let text = kept(&mut self.net_dev, "/proc/net/dev").and_then(Kept::read).unwrap_or("");
            let network = self.network.update(text, now, &mut network::sys_facts);
            out.insert("network".into(), network.unwrap_or(Value::Null));
        }
        if kinds.has(Kinds::GPU) {
            out.insert("gpu".into(), self.nvml.as_ref().map_or(Value::Null, Nvml::sample));
        }
        if kinds.has(Kinds::SENSORS) {
            self.sensors(out);
        }
        if kinds.has(Kinds::LOAD) {
            out.insert("load".into(), self.load());
        }
    }

    fn reset(&mut self) {
        self.cpu.reset();
        self.disks.reset();
        self.network.reset();
        self.procs.reset();
    }
}

impl Host {
    fn load(&mut self) -> Value {
        let loadavg = kept(&mut self.loadavg, "/proc/loadavg").and_then(Kept::read).unwrap_or("");
        let uptime = kept(&mut self.uptime, "/proc/uptime").and_then(Kept::read).unwrap_or("");
        memory::load_json(memory::parse_load(loadavg, uptime))
    }
}
