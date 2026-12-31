//! Report rate: ExtendedAdjustableReportRate (0x8061) or ReportRate (0x8060).
//! 0x8061 keeps one rate for the cable (0) and one for the receiver (1), and
//! a write sets the one in use.

use serde_json::Value;

use super::super::control::{Control, Kind};
use super::super::wire::{Fail, Session};
use super::{Part, mouse};

/// 0x8061 names a rate by its place here; its list is a bit per place.
const EXTENDED: [&str; 7] = ["hz125", "hz250", "hz500", "hz1000", "hz2000", "hz4000", "hz8000"];
/// 0x8060 names a rate by its period in milliseconds; its list is bit period-1.
const PERIODS: [(u8, &str); 4] = [(8, "hz125"), (4, "hz250"), (2, "hz500"), (1, "hz1000")];

struct Rate {
    index: u8,
    extended: bool,
    onboard: Option<u8>,
    /// The device's byte for each choice, slowest first.
    codes: Vec<(u8, &'static str)>,
}

fn connection(session: &Session) -> u8 {
    session.wire.wireless().into()
}

pub fn find(session: &mut Session, onboard: Option<u8>) -> Result<Option<Box<dyn Part>>, Fail> {
    let (found, extended) = match session.feature(0x8061)? {
        Some(found) => (Some(found), true),
        None => (session.feature(0x8060)?, false),
    };
    let Some(found) = found else { return Ok(None) };
    let on = connection(session);
    let codes: Vec<(u8, &str)> = if extended {
        let flags = u16::from_be_bytes(session.get(found.index, 1, &[on])?);
        (0u8..).zip(EXTENDED).filter(|(at, _)| flags & (1 << at) != 0).collect()
    } else {
        let [flags] = session.get(found.index, 0, &[])?;
        PERIODS.into_iter().filter(|(ms, _)| flags & (1 << (ms - 1)) != 0).collect()
    };
    let part = Rate { index: found.index, extended, onboard, codes };
    Ok((!part.codes.is_empty()).then(|| Box::new(part) as Box<dyn Part>))
}

impl Part for Rate {
    fn read(&self, session: &mut Session) -> Result<Vec<Control>, Fail> {
        let on = connection(session);
        let [code] = if self.extended {
            session.get(self.index, 2, &[on])?
        } else {
            session.get(self.index, 1, &[])?
        };
        let Some(&(_, value)) = self.codes.iter().find(|(c, _)| *c == code) else { return Ok(vec![]) };
        let choices = self.codes.iter().map(|(_, name)| name.to_string()).collect();
        let mut control = Control::new("reportRate", Kind::Choice { value: value.to_string(), choices });
        control.blocked_by = mouse::onboard(session, self.onboard)?;
        Ok(vec![control])
    }

    fn write(&self, session: &mut Session, _: &Control, value: &Value) -> Result<(), Fail> {
        let wanted = self.codes.iter().find(|(_, name)| Some(*name) == value.as_str());
        let &(code, _) = wanted.ok_or(Fail::Short)?;
        session.call(self.index, if self.extended { 3 } else { 2 }, &[code]).map(drop)
    }
}
