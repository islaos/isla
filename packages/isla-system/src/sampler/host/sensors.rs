//! The `sensors` kind's readings: the NVMe temperature and the fans.

use serde_json::{Map, Value, json};

use super::super::round1;
use super::super::sysfs::{self, Kept};
use super::Host;

pub(super) type Fan = (String, Kept);

impl Host {
    /// `sensors` and, beside it, `fans`.
    pub(super) fn sensors(&mut self, out: &mut Map<String, Value>) {
        out.insert("sensors".into(), json!({ "nvme": self.nvme() }));
        out.insert("fans".into(), self.fans());
    }

    /// The hottest NVMe drive.
    fn nvme(&mut self) -> Option<f64> {
        let drives = self.nvme.get_or_insert_with(|| {
            let dirs = sysfs::hwmons("nvme");
            dirs.iter().filter_map(|dir| Kept::open(dir.join("temp1_input"))).collect()
        });
        drives.iter_mut().filter_map(sysfs::celsius).reduce(f64::max).map(round1)
    }

    /// The fans that turn.
    fn fans(&mut self) -> Value {
        let fans = self.fans.get_or_insert_with(sysfs::fan_inputs);
        let turning = fans.iter_mut().filter_map(|(name, input)| {
            let rpm = input.number().filter(|rpm| *rpm > 0.0)?;
            Some(json!({ "name": name, "rpm": rpm as u64 }))
        });
        Value::Array(turning.collect())
    }
}
