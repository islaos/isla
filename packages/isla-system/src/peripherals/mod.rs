//! Logitech mice (HID++ 2.0) and Centurion headsets: `peripheralsWatch`,
//! the `peripherals` event and `peripheralSet`. PROTOCOL.md, "Peripherals".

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
