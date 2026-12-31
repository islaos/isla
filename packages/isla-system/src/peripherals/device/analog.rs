//! Analog main buttons (0x1B0C): one record per button,
//! `button, actuation<<2, rapid trigger<<2 | flag, haptics<<2`.
//! Function 0 answers the maxima, 1 sets a record, 2 gets it.

use serde_json::Value;

use super::super::control::Control;
use super::super::wire::{Fail, Session};
use super::Part;

/// The ids of each record byte, left button then right.
const IDS: [[&str; 3]; 2] = [
    ["actuationLeft", "rapidTriggerLeft", "hapticsLeft"],
    ["actuationRight", "rapidTriggerRight", "hapticsRight"],
];
/// Haptics may be off; a button cannot actuate or re-trigger at nothing.
const MIN: [i64; 3] = [1, 1, 0];

struct Analog {
    index: u8,
    max: [u8; 3],
    buttons: u8,
}

pub fn find(session: &mut Session) -> Result<Option<Box<dyn Part>>, Fail> {
    let Some(found) = session.feature(0x1b0c)? else { return Ok(None) };
    let [_, buttons, actuation, rapid, haptics] = session.get(found.index, 0, &[])?;
    let max = [actuation >> 2, rapid >> 2, haptics >> 2];
    Ok(Some(Box::new(Analog { index: found.index, max, buttons: buttons.min(2) })))
}

impl Part for Analog {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail> {
        let mut out = Vec::new();
        for button in 0..self.buttons {
            let record: [u8; 4] = session.get(self.index, 2, &[button])?;
            for (field, id) in IDS[usize::from(button)].into_iter().enumerate() {
                let value = i64::from(record[field + 1] >> 2);
                let max = i64::from(self.max[field]);
                if max > 0 {
                    out.push(Control::range(id, value, MIN[field], max));
                }
            }
        }
        Ok(out)
    }

    fn write(&self, session: &mut Session, control: &Control, value: &Value) -> Result<(), Fail> {
        let place = IDS.iter().zip(0u8..).find_map(|(ids, button)| {
            ids.iter().position(|id| *id == control.id).map(|field| (button, field + 1))
        });
        let (button, field) = place.ok_or(Fail::Short)?;
        let mut record: [u8; 4] = session.get(self.index, 2, &[button])?;
        let level = u8::try_from(value.as_i64().unwrap_or(0)).map_err(|_| Fail::Short)?;
        record[0] = button;
        record[field] = level << 2 | record[field] & 0b11;
        session.call(self.index, 1, &record).map(drop)
    }
}
