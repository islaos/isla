//! `processes` and `processTable`, both from one `/proc` pass, the table
//! joined with the GPU's use by pid.

use serde_json::{Map, Value};

use super::super::sysfs::{Kept, kept};
use super::super::{Kinds, cpu};
use super::Host;

impl Host {
    pub(super) fn processes_baseline(&mut self, added: Kinds, old: Kinds) {
        if added.has(Kinds::PROCESS_TABLE)
            && let Some(nvml) = &mut self.nvml
        {
            nvml.drain_apps();
        }
        if !added.has(Kinds::ANY_PROCESSES) || old.has(Kinds::ANY_PROCESSES) {
            return;
        }
        if let Some(stat) = kept(&mut self.stat, "/proc/stat").and_then(Kept::read) {
            let total = cpu::total_jiffies(stat);
            self.procs.reset();
            self.procs.refresh(total);
        }
    }

    pub(super) fn processes(&mut self, kinds: Kinds, out: &mut Map<String, Value>) {
        let stat = kept(&mut self.stat, "/proc/stat").and_then(Kept::read).unwrap_or("");
        let total = cpu::total_jiffies(stat);
        self.procs.used.clear();
        if kinds.has(Kinds::PROCESS_TABLE)
            && let Some(nvml) = &mut self.nvml
        {
            self.procs.used = nvml.apps();
        }
        let Some(top) = self.procs.refresh(total) else { return };
        if kinds.has(Kinds::PROCESSES) {
            out.insert("processes".into(), top);
        }
        if kinds.has(Kinds::PROCESS_TABLE) {
            out.insert("processTable".into(), self.procs.table());
        }
    }
}
