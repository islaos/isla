//! The contract's control objects: a reading turned into JSON, and a
//! request's value turned into the number written.

use serde_json::{Value, json};

use super::ddc::{self, Reading};
use super::link::Link;
use super::table::{self, Choices, Control, Kind};

/// A PROTOCOL.md error code and its message.
#[derive(Debug)]
pub struct Fail {
    pub code: &'static str,
    pub message: String,
}

impl Fail {
    pub fn new(code: &'static str, message: &str) -> Fail {
        Fail { code, message: message.to_string() }
    }
}

/// Every control the monitor answers; the others are left out. Brightness is
/// asked first: a monitor that never answers it has no DDC/CI.
pub fn read_all(link: &mut dyn Link, aoc: bool) -> Vec<Value> {
    if table::find("brightness").and_then(|control| ddc::get(link, control.code)).is_none() {
        return Vec::new();
    }
    table::offered(aoc).filter_map(|control| describe(control, ddc::get(link, control.code)?)).collect()
}

/// One control, or nothing when the monitor does not answer it.
pub fn read_one(link: &mut dyn Link, aoc: bool, control: &Control) -> Vec<Value> {
    if control.aoc && !aoc {
        return Vec::new();
    }
    ddc::get(link, control.code).and_then(|reading| describe(control, reading)).into_iter().collect()
}

/// Writes the control and returns it as it read back.
pub fn set(link: &mut dyn Link, aoc: bool, control: &Control, value: &Value) -> Result<Vec<Value>, Fail> {
    if control.aoc && !aoc {
        return Err(Fail::new("invalid", "control: not on this monitor"));
    }
    let reading = ddc::get(link, control.code)
        .ok_or_else(|| Fail::new("failed", "the monitor does not answer this control"))?;
    let raw = raw(&control.kind, reading.max, value)
        .ok_or_else(|| Fail::new("invalid", "value: not one this monitor takes"))?;
    let written = ddc::set(link, control.code, raw)
        .ok_or_else(|| Fail::new("failed", "the monitor did not take the value"))?;
    Ok(describe(control, written).into_iter().collect())
}

/// The choices within the maximum the monitor answered.
fn within(choices: Choices, max: u16) -> impl Iterator<Item = &'static (u16, &'static str)> {
    choices.iter().filter(move |(raw, _)| *raw <= max)
}

/// None for a control with nothing to choose; a value without a word is null.
fn describe(control: &Control, Reading { value, max }: Reading) -> Option<Value> {
    if max == 0 {
        return None;
    }
    let id = control.id;
    Some(match control.kind {
        Kind::Range => {
            json!({ "id": id, "kind": "range", "value": value.min(max), "min": 0, "max": max, "step": 1 })
        }
        Kind::Toggle => json!({ "id": id, "kind": "toggle", "value": value != 0 }),
        Kind::Choice(choices) => {
            let word = within(choices, max).find(|(raw, _)| *raw == value).map(|(_, word)| *word);
            let words: Vec<&str> = within(choices, max).map(|(_, word)| *word).collect();
            json!({ "id": id, "kind": "choice", "value": word, "choices": words })
        }
    })
}

fn raw(kind: &Kind, max: u16, value: &Value) -> Option<u16> {
    match kind {
        Kind::Range => u16::try_from(value.as_u64()?).ok().filter(|raw| *raw <= max),
        Kind::Toggle => value.as_bool().map(u16::from).filter(|raw| *raw <= max),
        Kind::Choice(choices) => {
            let word = value.as_str()?;
            within(choices, max).find(|(_, known)| *known == word).map(|(raw, _)| *raw)
        }
    }
}
