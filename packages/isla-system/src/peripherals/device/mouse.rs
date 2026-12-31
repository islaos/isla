//! A HID++ 2.0 mouse: its name, its stable id and the features it has.

use serde_json::Value;

use super::super::control::{Control, Kind};
use super::super::wire::{Fail, Feature, Hidpp, Session, Wire};
use super::{Device, Part, analog, battery::Gauge, dpi, hex, rate};

/// DeviceName's types that are mice.
const MICE: [u8; 2] = [3, 5];

/// The mouse at this device index, or None when it is something else.
pub fn open(session: &mut Session, device: u8) -> Result<Option<Device>, Fail> {
    let Some(name) = session.feature(0x0005)? else { return Ok(None) };
    let [kind] = session.get(name.index, 2, &[])?;
    let Some(info) = session.feature(0x0003)?.filter(|_| MICE.contains(&kind)) else { return Ok(None) };
    let unit: [u8; 5] = session.get(info.index, 0, &[])?;
    let wire: Box<dyn Wire> = Box::new(Hidpp { device });
    let id = format!("mouse-{}", hex(&unit[1..]));
    let mut mouse = Device::new(id, "mouse", read_name(session, name)?, wire);
    mouse.cell = Gauge::find(session)?;
    mouse.parts = parts(session)?;
    mouse.refresh(session.link, session.noticed)?;
    Ok(Some(mouse))
}

fn read_name(session: &mut Session, feature: Feature) -> Result<String, Fail> {
    let [len] = session.get(feature.index, 0, &[])?;
    let mut name = Vec::new();
    while name.len() < usize::from(len) {
        let chunk = session.call(feature.index, 1, &[name.len() as u8])?;
        if chunk.is_empty() {
            break;
        }
        name.extend(chunk);
    }
    name.truncate(usize::from(len));
    Ok(String::from_utf8_lossy(&name).trim_end_matches('\0').to_string())
}

fn parts(session: &mut Session) -> Result<Vec<Box<dyn Part>>, Fail> {
    let mut parts: Vec<Box<dyn Part>> = Vec::new();
    // First: it decides whether dpi and the report rate count.
    let onboard = session.feature(0x8100)?.map(|f| f.index);
    if let Some(index) = onboard {
        parts.push(Box::new(Onboard(index)));
    }
    parts.extend(dpi::find(session, onboard)?);
    parts.extend(rate::find(session, onboard)?);
    parts.extend(analog::find(session)?);
    Ok(parts)
}

/// Whether the profile in the mouse's memory rules.
pub fn onboard(session: &mut Session, index: Option<u8>) -> Result<Option<&'static str>, Fail> {
    let Some(index) = index else { return Ok(None) };
    let [mode] = session.get(index, 2, &[])?;
    Ok((mode == 1).then_some("onboardProfile"))
}

struct Onboard(u8);

impl Part for Onboard {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail> {
        let on = onboard(session, Some(self.0))?.is_some();
        Ok(vec![Control::new("onboardProfile", Kind::Toggle(on))])
    }

    fn write(&self, session: &mut Session, _: &Control, value: &Value) -> Result<(), Fail> {
        let mode = if value.as_bool() == Some(true) { 1 } else { 2 };
        session.call(self.0, 1, &[mode]).map(drop)
    }
}
