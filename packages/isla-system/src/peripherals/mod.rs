//! Logitech mice (HID++ 2.0) and Centurion headsets, and Keychron
//! keyboards: `peripheralsWatch`, the `peripherals` event and `peripheralSet`. PROTOCOL.md, "Peripherals".

mod clock;
mod control;
mod device;
mod fake;
mod host;
mod hub;
mod run;
mod store;
mod wire;

#[cfg(test)]
mod tests;

pub use run::{Peripherals, start};
