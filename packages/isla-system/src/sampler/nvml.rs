//! The NVIDIA GPU through NVML, loaded with `dlopen` (never `nvidia-smi`):
//! device 0's name, use, temperature, memory and power.

use std::ffi::{CStr, c_char, c_int, c_uint, c_void};

use serde_json::{Value, json};

use super::round1;

const LIBRARIES: [&CStr; 2] = [c"/run/opengl-driver/lib/libnvidia-ml.so.1", c"libnvidia-ml.so.1"];
const SUCCESS: c_int = 0;
const TEMPERATURE_GPU: c_int = 0;
/// NVML_DEVICE_NAME_V2_BUFFER_SIZE.
const NAME_SIZE: usize = 96;

type Device = *mut c_void;

#[repr(C)]
#[derive(Default)]
struct Utilization {
    gpu: c_uint,
    _memory: c_uint,
}

#[repr(C)]
#[derive(Default)]
struct Memory {
    total: u64,
    _free: u64,
    used: u64,
}

type Init = unsafe extern "C" fn() -> c_int;
type Shutdown = unsafe extern "C" fn() -> c_int;
type HandleByIndex = unsafe extern "C" fn(c_uint, *mut Device) -> c_int;
type Name = unsafe extern "C" fn(Device, *mut c_char, c_uint) -> c_int;
type Utilizations = unsafe extern "C" fn(Device, *mut Utilization) -> c_int;
type Temperature = unsafe extern "C" fn(Device, c_int, *mut c_uint) -> c_int;
type MemoryInfo = unsafe extern "C" fn(Device, *mut Memory) -> c_int;
type Power = unsafe extern "C" fn(Device, *mut c_uint) -> c_int;

/// NVML initialised on device 0; the library stays loaded for good.
pub struct Nvml {
    device: Device,
    utilization: Utilizations,
    temperature: Temperature,
    memory: MemoryInfo,
    power: Power,
    pub name: String,
}

/// The symbol `name` of `lib` as a function of type `F`.
///
/// # Safety
/// `F` must be the symbol's real function pointer type.
unsafe fn symbol<F: Copy>(lib: *mut c_void, name: &CStr) -> Option<F> {
    // SAFETY: a valid handle and C string; a non-null result is the
    // function, of type F by the caller's promise.
    unsafe {
        let pointer = libc::dlsym(lib, name.as_ptr());
        (!pointer.is_null()).then(|| std::mem::transmute_copy::<*mut c_void, F>(&pointer))
    }
}

/// Every function the helper calls, resolved before `nvmlInit_v2`, so a
/// library missing one is closed without ever being initialised.
struct Symbols {
    init: Init,
    shutdown: Shutdown,
    handle: HandleByIndex,
    name: Name,
    utilization: Utilizations,
    temperature: Temperature,
    memory: MemoryInfo,
    power: Power,
}

impl Symbols {
    /// # Safety
    /// `lib` must be a live handle of libnvidia-ml.
    unsafe fn resolve(lib: *mut c_void) -> Option<Symbols> {
        // SAFETY: each type follows nvml.h for its symbol.
        unsafe {
            Some(Symbols {
                init: symbol(lib, c"nvmlInit_v2")?,
                shutdown: symbol(lib, c"nvmlShutdown")?,
                handle: symbol(lib, c"nvmlDeviceGetHandleByIndex_v2")?,
                name: symbol(lib, c"nvmlDeviceGetName")?,
                utilization: symbol(lib, c"nvmlDeviceGetUtilizationRates")?,
                temperature: symbol(lib, c"nvmlDeviceGetTemperature")?,
                memory: symbol(lib, c"nvmlDeviceGetMemoryInfo")?,
                power: symbol(lib, c"nvmlDeviceGetPowerUsage")?,
            })
        }
    }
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
