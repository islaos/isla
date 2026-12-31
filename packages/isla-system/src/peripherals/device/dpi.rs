//! Sensitivity: AdjustableDpi (0x2201) or ExtendedAdjustableDpi (0x2202),
//! first sensor, both axes alike.

use serde_json::Value;

use super::super::control::{Control, Kind};
use super::super::wire::{Fail, Session};
use super::{Part, mouse};

struct Dpi {
    index: u8,
    extended: bool,
    onboard: Option<u8>,
    /// Every value the sensor takes, ascending.
    list: Vec<u16>,
}

pub fn find(session: &mut Session, onboard: Option<u8>) -> Result<Option<Box<dyn Part>>, Fail> {
    let (found, extended) = match session.feature(0x2202)? {
        Some(found) => (Some(found), true),
        None => (session.feature(0x2201)?, false),
    };
    let Some(found) = found else { return Ok(None) };
    let list = list(session, found.index, extended)?;
    let part = Dpi { index: found.index, extended, onboard, list };
    Ok((!part.list.is_empty()).then(|| Box::new(part) as Box<dyn Part>))
}

/// The list comes in pages that may split a value in two.
fn list(session: &mut Session, index: u8, extended: bool) -> Result<Vec<u16>, Fail> {
    let (function, skip) = if extended { (2, 3) } else { (1, 1) };
    let mut bytes = Vec::new();
    for page in 0..=u8::MAX {
        let data = session.call(index, function, &[0, 0, page])?;
        bytes.extend_from_slice(data.get(skip..).ok_or(Fail::Short)?);
        let words = words(&bytes);
        if words.contains(&0) || data.len() <= skip {
            break;
        }
    }
    Ok(expand(&words(&bytes)))
}

fn words(bytes: &[u8]) -> Vec<u16> {
    bytes.as_chunks::<2>().0.iter().map(|&pair| u16::from_be_bytes(pair)).collect()
}

/// A word above 0xe000 is a step: from the value before it to the one after.
pub fn expand(words: &[u16]) -> Vec<u16> {
    let mut out: Vec<u16> = Vec::new();
    let mut words = words.iter().copied().take_while(|&w| w != 0);
    while let Some(word) = words.next() {
        if word < 0xe000 {
            out.push(word);
            continue;
        }
        let (step, last) = (usize::from(word & 0x1fff), words.next().unwrap_or(0));
        if let Some(&from) = out.last().filter(|_| step > 0) {
            out.extend((from..=last).step_by(step).skip(1));
        }
    }
    out
}

impl Dpi {
    fn current(&self, session: &mut Session) -> Result<u16, Fail> {
        let (value, default) = if self.extended {
            let [_, a, b, c, d] = session.get(self.index, 5, &[0])?;
            ([a, b], [c, d])
        } else {
            let [_, a, b, c, d] = session.get(self.index, 2, &[0])?;
            ([a, b], [c, d])
        };
        let value = u16::from_be_bytes(value);
        Ok(if value == 0 { u16::from_be_bytes(default) } else { value })
    }

    fn nearest(&self, wanted: i64) -> u16 {
        let near = self.list.iter().min_by_key(|&&v| (i64::from(v) - wanted).abs());
        near.copied().unwrap_or(0)
    }

    fn step(&self) -> i64 {
        let gaps = self.list.windows(2).map(|w| i64::from(w[1] - w[0]));
        gaps.min().unwrap_or(1).max(1)
    }
}

impl Part for Dpi {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail> {
        let value = i64::from(self.current(session)?);
        let (min, max) = (self.list.first(), self.list.last());
        let (min, max) = (min.map_or(0, |&v| v.into()), max.map_or(0, |&v| v.into()));
        let mut control = Control::new("dpi", Kind::Range { value, min, max, step: self.step() });
        control.blocked_by = mouse::onboard(session, self.onboard)?;
        Ok(vec![control])
    }

    fn write(&self, session: &mut Session, _: &Control, value: &Value) -> Result<(), Fail> {
        let [high, low] = self.nearest(value.as_i64().unwrap_or(0)).to_be_bytes();
        if !self.extended {
            return session.call(self.index, 3, &[0, high, low]).map(drop);
        }
        // The lift off distance stays; a sensor without a Y axis takes zero.
        let now: [u8; 10] = session.get(self.index, 5, &[0])?;
        let [_, capabilities] = session.get(self.index, 1, &[0]).map(|[a, _, c]: [u8; 3]| [a, c])?;
        let (y_high, y_low) = if capabilities & 1 != 0 { (high, low) } else { (0, 0) };
        session.call(self.index, 6, &[0, high, low, y_high, y_low, now[9]]).map(drop)
    }
}
