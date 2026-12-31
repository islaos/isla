//! The numbers a library or a card may lack: power limit, graphics clock
//! and fan, each null without its symbol or when the call fails.

use std::ffi::{c_uint, c_void};

use serde_json::{Value, json};

use super::super::round1;
use super::ffi::{CLOCK_GRAPHICS, Device, Power, SUCCESS, Temperature, symbol};

pub(super) struct Extra {
    limit: Option<Power>,
    clock: Option<Temperature>,
    fan: Option<Power>,
}

impl Extra {
    /// # Safety
    /// `lib` must be a live handle of libnvidia-ml.
    pub(super) unsafe fn resolve(lib: *mut c_void) -> Extra {
        // SAFETY: each type follows nvml.h for its symbol.
        unsafe {
            Extra {
                limit: symbol(lib, c"nvmlDeviceGetEnforcedPowerLimit")
                    .or_else(|| symbol(lib, c"nvmlDeviceGetPowerManagementLimit")),
                clock: symbol(lib, c"nvmlDeviceGetClockInfo"),
                fan: symbol(lib, c"nvmlDeviceGetFanSpeed"),
            }
        }
    }

    /// Adds `powerLimit`, `clock` and `fan` to the `gpu` field.
    pub(super) fn add(&self, device: Device, gpu: &mut Value) {
        let limit = self.limit.and_then(|f| read(|out| unsafe { f(device, out) }));
        let clock = self.clock.and_then(|f| read(|out| unsafe { f(device, CLOCK_GRAPHICS, out) }));
        let fan = self.fan.and_then(|f| read(|out| unsafe { f(device, out) }));
        gpu["powerLimit"] = json!(limit.map(|milliwatts| round1(f64::from(milliwatts) / 1000.0)));
        gpu["clock"] = json!(clock);
        gpu["fan"] = json!(fan.map(|percent| percent.min(100)));
    }
}

/// The number `call` writes, when it succeeds.
fn read(call: impl FnOnce(*mut c_uint) -> i32) -> Option<c_uint> {
    let mut value: c_uint = 0;
    (call(&mut value) == SUCCESS).then_some(value)
}
