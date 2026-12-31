//! A Centurion headset: the dongle's features, the bridge to the headset,
//! and the headset's own.

use super::super::wire::{Centurion, Fail, Session, Wire};
use super::{Device, Part, battery::Gauge, eq, hex, simple};

const BRIDGE: u16 = 0x0003;
const INFO: u16 = 0x0100;

/// `wire` reaches the dongle (or a wired headset) and has no bridge yet.
pub fn open(session: &mut Session, mut wire: Centurion, name: &str) -> Result<Option<Device>, Fail> {
    let serial = serial(session)?;
    wire.bridge = session.feature(BRIDGE)?.map(|f| f.index);
    let headset = {
        let link = &mut *session.link;
        let mut through = Session { link, wire: &wire, noticed: &mut *session.noticed };
        let id = serial.map_or_else(|| name.replace(' ', "-").to_lowercase(), |s| hex(&s));
        let boxed: Box<dyn Wire> = Box::new(wire);
        let mut headset = Device::new(format!("headset-{id}"), "headset", name.to_string(), boxed);
        headset.cell = through.feature(0x0104)?.map(|f| Gauge::Charge(f.index));
        headset.parts = parts(&mut through)?;
        headset.refresh(through.link, through.noticed)?;
        headset
    };
    Ok((!headset.parts.is_empty()).then_some(headset))
}

/// DeviceInfo's serial: a length and that many characters.
fn serial(session: &mut Session) -> Result<Option<Vec<u8>>, Fail> {
    let Some(info) = session.feature(INFO)? else { return Ok(None) };
    let data = session.call(info.index, 2, &[])?;
    let text = data.split_first().and_then(|(len, rest)| rest.get(..usize::from(*len)));
    Ok(text.filter(|t| !t.is_empty()).map(<[u8]>::to_vec))
}

fn parts(session: &mut Session) -> Result<Vec<Box<dyn Part>>, Fail> {
    let mut parts = simple::find(session)?;
    parts.extend(eq::find(session)?);
    Ok(parts)
}
