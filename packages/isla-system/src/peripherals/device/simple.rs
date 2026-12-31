//! The headset's one byte settings: sidetone, switches and auto sleep.

use serde_json::Value;

use super::super::control::{Control, Kind};
use super::super::wire::{Fail, Feature, Session};
use super::Part;

const MIC_MUTE: u16 = 0x0601;
const SIDETONE: u16 = 0x0604;
const AUTO_SLEEP: u16 = 0x0108;

/// Every switch reads with function 0 and writes with function 1.
const SWITCHES: [(u16, &str); 3] =
    [(MIC_MUTE, "micMute"), (0x0602, "micNoiseReduction"), (0x0618, "ecoMode")];

struct Switch(u8, &'static str);

impl Part for Switch {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail> {
        let [on] = session.get(self.0, 0, &[])?;
        Ok(vec![Control::new(self.1, Kind::Toggle(on != 0))])
    }

    fn write(&self, session: &mut Session, _: &Control, value: &Value) -> Result<(), Fail> {
        session.call(self.0, 1, &[u8::from(value.as_bool() == Some(true))]).map(drop)
    }
}

/// Sidetone in the headset's own steps. From version 2 the level follows a
/// reserved byte.
struct Sidetone {
    feature: Feature,
    steps: u8,
}

impl Part for Sidetone {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail> {
        let data = session.call(self.feature.index, 0, &[])?;
        let level = *data.get(if self.feature.version > 1 { 3 } else { 2 }).ok_or(Fail::Short)?;
        Ok(vec![Control::range("sidetone", level.into(), 0, i64::from(self.steps) - 1)])
    }

    fn write(&self, session: &mut Session, _: &Control, value: &Value) -> Result<(), Fail> {
        let level = u8::try_from(value.as_i64().unwrap_or(0)).map_err(|_| Fail::Short)?;
        // The microphone as the headset numbers it: another one is refused.
        let [_, microphone] = session.get(self.feature.index, 0, &[])?;
        let params: &[u8] =
            if self.feature.version > 1 { &[microphone, 0xff, level] } else { &[microphone, level] };
        session.call(self.feature.index, 1, params).map(drop)
    }
}

/// The idle minutes. Version 3 keeps them in the second byte, later ones in
/// the first of three; the other bytes are written back as they were.
struct Sleep(Feature);

impl Sleep {
    fn slot(&self) -> (usize, usize) {
        match self.0.version {
            3 => (1, 2),
            v if v >= 4 => (0, 3),
            _ => (0, 1),
        }
    }
}

impl Part for Sleep {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail> {
        let data = session.call(self.0.index, 0, &[])?;
        let minutes = *data.get(self.slot().0).ok_or(Fail::Short)?;
        Ok(vec![Control::range("autoSleep", minutes.into(), 0, 255)])
    }

    fn write(&self, session: &mut Session, _: &Control, value: &Value) -> Result<(), Fail> {
        let (at, len) = self.slot();
        let data = session.call(self.0.index, 0, &[])?;
        let mut params = data.get(..len).ok_or(Fail::Short)?.to_vec();
        params[at] = u8::try_from(value.as_i64().unwrap_or(0)).map_err(|_| Fail::Short)?;
        session.call(self.0.index, 1, &params).map(drop)
    }
}

pub fn find(session: &mut Session) -> Result<Vec<Box<dyn Part>>, Fail> {
    let mut parts: Vec<Box<dyn Part>> = Vec::new();
    if let Some(feature) = session.feature(SIDETONE)? {
        // Before version 2 the level is a percentage.
        let steps = if feature.version > 1 { session.get::<3>(feature.index, 2, &[])?[2] } else { 101 };
        if steps > 1 {
            parts.push(Box::new(Sidetone { feature, steps }));
        }
    }
    for (id, control) in SWITCHES {
        if let Some(feature) = session.feature(id)? {
            parts.push(Box::new(Switch(feature.index, control)));
        }
    }
    if let Some(feature) = session.feature(AUTO_SLEEP)? {
        parts.push(Box::new(Sleep(feature)));
    }
    Ok(parts)
}
