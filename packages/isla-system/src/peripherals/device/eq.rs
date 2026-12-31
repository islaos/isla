//! The headset's parametric equalizer (0x020D, version 2): gains of the
//! active slot. A band is `frequency u16, filter, gain u16`, the gain
//! counting steps up from the lowest dB.

use serde_json::Value;

use super::super::control::{Control, Kind};
use super::super::wire::{Fail, Session};
use super::Part;

const BAND: usize = 5;
/// More bands do not fit one frame.
const MAX_BANDS: usize = 10;

struct Equalizer {
    index: u8,
    min: i64,
    max: i64,
    steps: i64,
}

pub fn find(session: &mut Session) -> Result<Option<Box<dyn Part>>, Fail> {
    let Some(found) = session.feature(0x020d)?.filter(|f| f.version >= 2) else { return Ok(None) };
    let info: [u8; 6] = session.get(found.index, 0, &[])?;
    let (min, max) = (i64::from(info[2] as i8), i64::from(info[3] as i8));
    let steps = i64::from(u16::from_be_bytes([info[4], info[5]]));
    let part = Equalizer { index: found.index, min, max, steps };
    Ok((steps > 1 && max > min).then(|| Box::new(part) as Box<dyn Part>))
}

impl Equalizer {
    /// The active slot and its bands as sent.
    fn bands(&self, session: &mut Session) -> Result<(u8, Vec<[u8; BAND]>), Fail> {
        let [slot] = session.get(self.index, 3, &[0])?;
        let data = session.call(self.index, 1, &[0, slot])?;
        let body = data.get(1..).ok_or(Fail::Short)?;
        let bands = body.as_chunks::<BAND>().0.iter().copied();
        Ok((slot, bands.take_while(|b| b[0] != 0 || b[1] != 0).collect()))
    }

    fn decibels(&self, band: &[u8; BAND]) -> i64 {
        let raw = i64::from(u16::from_be_bytes([band[3], band[4]]));
        let span = (raw * (self.max - self.min)) as f64 / (self.steps - 1) as f64;
        (self.min as f64 + span).round() as i64
    }

    fn raw(&self, decibels: i64) -> [u8; 2] {
        let span = ((decibels - self.min) * (self.steps - 1)) as f64 / (self.max - self.min) as f64;
        (span.round().clamp(0.0, (self.steps - 1) as f64) as u16).to_be_bytes()
    }
}

fn label(band: &[u8; BAND]) -> String {
    format!("{} Hz", u16::from_be_bytes([band[0], band[1]]))
}

impl Part for Equalizer {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail> {
        let (_, bands) = self.bands(session)?;
        if bands.is_empty() || bands.len() > MAX_BANDS {
            return Ok(vec![]);
        }
        let values = bands.iter().map(|b| self.decibels(b)).collect();
        let labels = bands.iter().map(label).collect();
        let kind = Kind::Bands { values, min: self.min, max: self.max, labels };
        Ok(vec![Control::new("equalizer", kind)])
    }

    fn write(&self, session: &mut Session, _: &Control, value: &Value) -> Result<(), Fail> {
        let (slot, bands) = self.bands(session)?;
        let gains = value.as_array().ok_or(Fail::Short)?;
        let mut params = vec![0, slot, 0];
        for (mut band, gain) in bands.into_iter().zip(gains) {
            // An untouched band keeps its exact step.
            let wanted = gain.as_i64().unwrap_or(0);
            if wanted != self.decibels(&band) {
                [band[3], band[4]] = self.raw(wanted);
            }
            params.extend(band);
        }
        session.call(self.index, 2, &params).map(drop)
    }
}
