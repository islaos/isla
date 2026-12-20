//! The NVIDIA GPU through NVML, loaded with `dlopen` (never `nvidia-smi`):
//! device 0's name, use, temperature, memory and power.

use std::ffi::{CStr, c_char, c_uint};

use serde_json::{Value, json};

use super::round1;
use ffi::{
    Device, LIBRARIES, Memory, MemoryInfo, NAME_SIZE, Power, SUCCESS, Symbols, TEMPERATURE_GPU, Temperature,
    Utilization, Utilizations,
};

mod ffi;

/// NVML initialised on device 0; the library stays loaded for good.
pub struct Nvml {
    device: Device,
    utilization: Utilizations,
    temperature: Temperature,
    memory: MemoryInfo,
    power: Power,
    pub name: String,
}

impl Nvml {
    /// None when the library is missing, lacks a function, fails to init or
    /// has no device. Every failure leaves nothing behind: NVML shut down
    /// once initialised, the library closed.
    pub fn load() -> Option<Nvml> {
        // SAFETY: the types follow nvml.h; NVML is used from this thread only.
        unsafe {
            let lib = LIBRARIES
                .iter()
                .map(|path| libc::dlopen(path.as_ptr(), libc::RTLD_NOW | libc::RTLD_LOCAL))
                .find(|lib| !lib.is_null())?;
            let Some(s) = Symbols::resolve(lib) else {
                libc::dlclose(lib);
                return None;
            };
            if (s.init)() != SUCCESS {
                libc::dlclose(lib);
                return None;
            }
            let mut device: Device = std::ptr::null_mut();
            if (s.handle)(0, &mut device) != SUCCESS {
                (s.shutdown)();
                libc::dlclose(lib);
                return None;
            }
            let mut buf = [0 as c_char; NAME_SIZE];
            let name = if (s.name)(device, buf.as_mut_ptr(), NAME_SIZE as c_uint) == SUCCESS {
                CStr::from_ptr(buf.as_ptr()).to_string_lossy().into_owned()
            } else {
                String::new()
            };
            Some(Nvml {
                device,
                utilization: s.utilization,
                temperature: s.temperature,
                memory: s.memory,
                power: s.power,
                name,
            })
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
                (self.utilization)(self.device, &mut utilization) == SUCCESS,
                (self.temperature)(self.device, TEMPERATURE_GPU, &mut temperature) == SUCCESS,
                (self.memory)(self.device, &mut memory) == SUCCESS,
                (self.power)(self.device, &mut power) == SUCCESS,
            )
        };
        json!({
            "usage": usage.then_some(utilization.gpu),
            "temp": temp.then_some(temperature),
            "memUsed": mem.then_some(memory.used),
            "memTotal": mem.then_some(memory.total),
            "power": watts.then(|| round1(f64::from(power) / 1000.0)),
        })
    }
}
