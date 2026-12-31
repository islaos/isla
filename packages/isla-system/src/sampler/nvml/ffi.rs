//! NVML's C surface: the library paths, the structs and function pointer
//! types of nvml.h, and the symbols resolved from the loaded library.

use std::ffi::{CStr, c_char, c_int, c_uint, c_void};

pub(super) const LIBRARIES: [&CStr; 2] = [c"/run/opengl-driver/lib/libnvidia-ml.so.1", c"libnvidia-ml.so.1"];
pub(super) const SUCCESS: c_int = 0;
pub(super) const TEMPERATURE_GPU: c_int = 0;
pub(super) const CLOCK_GRAPHICS: c_int = 0;
pub(super) const ERROR_NOT_FOUND: c_int = 6;
pub(super) const ERROR_INSUFFICIENT_SIZE: c_int = 7;
/// NVML_DEVICE_NAME_V2_BUFFER_SIZE.
pub(super) const NAME_SIZE: usize = 96;

pub(super) type Device = *mut c_void;

#[repr(C)]
#[derive(Default)]
pub(super) struct Utilization {
    pub(super) gpu: c_uint,
    pub(super) _memory: c_uint,
}

#[repr(C)]
#[derive(Default)]
pub(super) struct Memory {
    pub(super) total: u64,
    pub(super) _free: u64,
    pub(super) used: u64,
}

type Init = unsafe extern "C" fn() -> c_int;
type Shutdown = unsafe extern "C" fn() -> c_int;
type HandleByIndex = unsafe extern "C" fn(c_uint, *mut Device) -> c_int;
type Name = unsafe extern "C" fn(Device, *mut c_char, c_uint) -> c_int;
pub(super) type Utilizations = unsafe extern "C" fn(Device, *mut Utilization) -> c_int;
pub(super) type Temperature = unsafe extern "C" fn(Device, c_int, *mut c_uint) -> c_int;
pub(super) type MemoryInfo = unsafe extern "C" fn(Device, *mut Memory) -> c_int;
pub(super) type Power = unsafe extern "C" fn(Device, *mut c_uint) -> c_int;

/// The symbol `name` of `lib` as a function of type `F`.
///
/// # Safety
/// `F` must be the symbol's real function pointer type.
pub(super) unsafe fn symbol<F: Copy>(lib: *mut c_void, name: &CStr) -> Option<F> {
    // SAFETY: a valid handle and C string; a non-null result is the
    // function, of type F by the caller's promise.
    unsafe {
        let pointer = libc::dlsym(lib, name.as_ptr());
        (!pointer.is_null()).then(|| std::mem::transmute_copy::<*mut c_void, F>(&pointer))
    }
}

/// Every function the helper calls, resolved before `nvmlInit_v2`, so a
/// library missing one is closed without ever being initialised.
pub(super) struct Symbols {
    pub(super) init: Init,
    pub(super) shutdown: Shutdown,
    pub(super) handle: HandleByIndex,
    pub(super) name: Name,
    pub(super) utilization: Utilizations,
    pub(super) temperature: Temperature,
    pub(super) memory: MemoryInfo,
    pub(super) power: Power,
}

impl Symbols {
    /// # Safety
    /// `lib` must be a live handle of libnvidia-ml.
    pub(super) unsafe fn resolve(lib: *mut c_void) -> Option<Symbols> {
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
