//! The GPU's use by pid: the graphics and compute contexts' memory and the
//! utilization samples since the last reading.

use std::collections::HashMap;
use std::ffi::{c_int, c_uint, c_void};

use super::super::procs::GpuUse;
use super::ffi::{Device, ERROR_INSUFFICIENT_SIZE, ERROR_NOT_FOUND, SUCCESS, symbol};

/// nvml.h's "not available": all ones.
const NOT_AVAILABLE: u64 = u64::MAX;

/// nvmlProcessInfo_t (`nvmlProcessInfo_v2_st`), what the `_v3` calls fill.
#[repr(C)]
#[derive(Clone, Copy, Default)]
pub(super) struct ProcessInfo {
    pub(super) pid: c_uint,
    pub(super) used_memory: u64,
    pub(super) _gpu_instance: c_uint,
    pub(super) _compute_instance: c_uint,
}

/// nvmlProcessUtilizationSample_t.
#[repr(C)]
#[derive(Clone, Copy, Default)]
pub(super) struct Sample {
    pub(super) pid: c_uint,
    pub(super) time_stamp: u64,
    pub(super) sm: c_uint,
    pub(super) _memory: c_uint,
    pub(super) _encoder: c_uint,
    pub(super) _decoder: c_uint,
}

type Running = unsafe extern "C" fn(Device, *mut c_uint, *mut ProcessInfo) -> c_int;
type Utilization = unsafe extern "C" fn(Device, *mut Sample, *mut c_uint, u64) -> c_int;

pub(super) struct Apps {
    running: [Option<Running>; 2],
    utilization: Option<Utilization>,
    /// The newest sample's timestamp.
    seen: u64,
}

impl Apps {
    /// # Safety
    /// `lib` must be a live handle of libnvidia-ml.
    pub(super) unsafe fn resolve(lib: *mut c_void) -> Apps {
        // SAFETY: each type follows nvml.h for its symbol.
        unsafe {
            Apps {
                running: [
                    symbol(lib, c"nvmlDeviceGetGraphicsRunningProcesses_v3"),
                    symbol(lib, c"nvmlDeviceGetComputeRunningProcesses_v3"),
                ],
                utilization: symbol(lib, c"nvmlDeviceGetProcessUtilization"),
                seen: 0,
            }
        }
    }

    pub(super) fn read(&mut self, device: Device) -> HashMap<u32, GpuUse> {
        let mut infos = Vec::new();
        for call in self.running.into_iter().flatten() {
            // SAFETY: the buffer holds the `count` entries passed.
            infos.extend(fill(|out, count| unsafe { call(device, count, out) }).unwrap_or_default());
        }
        let samples = self.utilization.and_then(|call| {
            let since = self.seen;
            // SAFETY: as above.
            fill(|out, count| unsafe { call(device, out, count, since) })
        });
        let fresh = samples.map(|mut samples| {
            samples.retain(|sample| sample.pid != 0 && sample.time_stamp > self.seen);
            self.seen = samples.iter().map(|sample| sample.time_stamp).fold(self.seen, u64::max);
            samples
        });
        join(&infos, fresh.as_deref())
    }
}

/// NVML's two calls: the size with no buffer, then the entries, again while
/// they outgrow it. None when the call fails; "not found" is no entries.
pub(super) fn fill<T: Clone + Default>(call: impl Fn(*mut T, &mut c_uint) -> c_int) -> Option<Vec<T>> {
    let mut entries = Vec::new();
    let mut count = 0;
    let mut status = call(std::ptr::null_mut(), &mut count);
    for _ in 0..3 {
        if status != ERROR_INSUFFICIENT_SIZE {
            break;
        }
        // Room for those that appear between the two calls.
        count += 8;
        entries.resize(count as usize, T::default());
        status = call(entries.as_mut_ptr(), &mut count);
    }
    match status {
        SUCCESS => entries.truncate(count as usize),
        ERROR_NOT_FOUND => entries.clear(),
        _ => return None,
    }
    Some(entries)
}

/// A pid in both lists counts once. Its use is its samples' mean, 0 with
/// none, and unknown when the card does not answer (`samples` None).
pub(super) fn join(infos: &[ProcessInfo], samples: Option<&[Sample]>) -> HashMap<u32, GpuUse> {
    let mut used: HashMap<u32, GpuUse> = HashMap::new();
    for info in infos {
        let memory = (info.used_memory != NOT_AVAILABLE).then_some(info.used_memory);
        let entry = used.entry(info.pid).or_default();
        entry.memory = entry.memory.max(memory);
        entry.usage = samples.map(|_| 0.0);
    }
    let mut sums: HashMap<u32, (u64, u32)> = HashMap::new();
    for sample in samples.unwrap_or_default() {
        let sum = sums.entry(sample.pid).or_default();
        sum.0 += u64::from(sample.sm.min(100));
        sum.1 += 1;
    }
    for (pid, (total, count)) in sums {
        used.entry(pid).or_default().usage = Some(total as f64 / f64::from(count));
    }
    used
}
