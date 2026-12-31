//! The NVIDIA GPU through NVML, loaded with `dlopen` (never `nvidia-smi`):
//! device 0's name, numbers and use by process.

use std::collections::HashMap;
use std::ffi::{CStr, c_char, c_uint};

use serde_json::{Value, json};

use super::procs::GpuUse;
use super::round1;
use extra::Extra;
use ffi::{Device, LIBRARIES, Memory, NAME_SIZE, SUCCESS, Symbols, TEMPERATURE_GPU, Utilization};

mod apps;
mod extra;
mod ffi;
#[cfg(test)]
mod tests;

/// NVML initialised on device 0; the library stays loaded for good.
pub struct Nvml {
    device: Device,
    s: Symbols,
    extra: Extra,
    apps: apps::Apps,
    pub name: String,
}

impl Nvml {
    /// None when the library is missing, lacks a required function, fails
    /// to init or has no device. Every failure leaves nothing behind: NVML
    /// shut down once initialised, the library closed.
    pub fn load() -> Option<Nvml> {
        // SAFETY: the types follow nvml.h; NVML is used from this thread only.
        unsafe {
            let lib = LIBRARIES
                .iter()
                .map(|path| libc::dlopen(path.as_ptr(), libc::RTLD_NOW | libc::RTLD_LOCAL))
                .find(|lib| !lib.is_null())?;
            let Some((s, device)) = Symbols::resolve(lib).and_then(|s| init(s)) else {
                libc::dlclose(lib);
                return None;
            };
            let extra = Extra::resolve(lib);
            let apps = apps::Apps::resolve(lib);
            let name = name_of(&s, device);
            Some(Nvml { device, s, extra, apps, name })
        }
    }

    /// The `gpu` field; a failing call makes its own fields null.
    pub fn sample(&self) -> Value {
        let mut utilization = Utilization::default();
        let mut temperature: c_uint = 0;
        let mut memory = Memory::default();
        let mut power: c_uint = 0;
        // SAFETY: the device handle from init and out pointers to live values.
        let (usage, temp, mem, watts) = unsafe {
            (
                (self.s.utilization)(self.device, &mut utilization) == SUCCESS,
                (self.s.temperature)(self.device, TEMPERATURE_GPU, &mut temperature) == SUCCESS,
                (self.s.memory)(self.device, &mut memory) == SUCCESS,
                (self.s.power)(self.device, &mut power) == SUCCESS,
            )
        };
        let mut gpu = json!({
            "usage": usage.then_some(utilization.gpu),
            "temp": temp.then_some(temperature),
            "memUsed": mem.then_some(memory.used),
            "memTotal": mem.then_some(memory.total),
            "power": watts.then(|| round1(f64::from(power) / 1000.0)),
        });
        self.extra.add(self.device, &mut gpu);
        gpu
    }

    /// Forgets the utilization seen so far: the next `apps` covers from now.
    pub fn drain_apps(&mut self) {
        self.apps.read(self.device);
    }

    /// The GPU's use by pid since the last call.
    pub fn apps(&mut self) -> HashMap<u32, GpuUse> {
        self.apps.read(self.device)
    }
}

/// # Safety
/// `s` must be libnvidia-ml's functions.
unsafe fn init(s: Symbols) -> Option<(Symbols, Device)> {
    // SAFETY: the types follow nvml.h.
    unsafe {
        if (s.init)() != SUCCESS {
            return None;
        }
        let mut device: Device = std::ptr::null_mut();
        if (s.handle)(0, &mut device) != SUCCESS {
            (s.shutdown)();
            return None;
        }
        Some((s, device))
    }
}

/// # Safety
/// `device` must come from `s`'s library.
unsafe fn name_of(s: &Symbols, device: Device) -> String {
    let mut buf = [0 as c_char; NAME_SIZE];
    // SAFETY: a live device and a buffer of the size passed; NVML
    // terminates the string.
    unsafe {
        if (s.name)(device, buf.as_mut_ptr(), NAME_SIZE as c_uint) != SUCCESS {
            return String::new();
        }
        CStr::from_ptr(buf.as_ptr()).to_string_lossy().into_owned()
    }
}
