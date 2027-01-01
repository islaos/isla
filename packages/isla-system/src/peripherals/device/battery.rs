//! The charge, from whichever battery feature the device has.

use super::super::wire::{Fail, Session};

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Battery {
    pub percent: u8,
    pub charging: bool,
}

#[derive(Clone, Copy)]
pub enum Gauge {
    /// 0x1004
    Unified(u8),
    /// 0x1000
    Status(u8),
    /// Centurion 0x0104
    Charge(u8),
    /// A Keychron keyboard's own command, with the product behind a receiver.
    Keyboard(Option<u16>),
}

impl Gauge {
    pub fn find(session: &mut Session) -> Result<Option<Gauge>, Fail> {
        if let Some(found) = session.feature(0x1004)? {
            return Ok(Some(Gauge::Unified(found.index)));
        }
        Ok(session.feature(0x1000)?.map(|found| Gauge::Status(found.index)))
    }

    pub fn read(self, session: &mut Session) -> Result<Battery, Fail> {
        let (index, function, charging) = match self {
            Gauge::Unified(index) => (index, 1, 1..=3),
            Gauge::Status(index) => (index, 0, 1..=4),
            Gauge::Charge(index) => (index, 0, 1..=3),
            Gauge::Keyboard(_) => return Err(Fail::Short),
        };
        let [percent, _, status] = session.get(index, function, &[])?;
        Ok(Battery { percent: percent.min(100), charging: charging.contains(&status) })
    }
}
