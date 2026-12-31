//! What one bus's worker remembers between requests, and how much each one
//! reads: a write is answered with the control written, and everything is read
//! again only when it can have moved others.

use serde_json::Value;

use super::controls::{self, Fail};
use super::ddc;
use super::link::Link;
use super::table::{self, Control};

/// The controls whose write moves others: a game mode, the preset, a gain.
const MOVERS: [&str; 5] = ["gameMode", "colorPreset", "redGain", "greenGain", "blueGain"];

/// What a request asks of a monitor.
pub enum Action {
    /// Every control, or only the one named.
    Read(Option<&'static Control>),
    Write(&'static Control, Value),
}

#[derive(Default)]
pub struct Session {
    /// Whether a game mode was on at the last look; None before any.
    gaming: Option<bool>,
}

impl Session {
    pub fn run(&mut self, link: &mut dyn Link, aoc: bool, action: &Action) -> Result<Vec<Value>, Fail> {
        let controls = match action {
            Action::Read(None) => controls::read_all(link, aoc),
            Action::Read(Some(control)) => controls::read_one(link, aoc, control),
            Action::Write(control, value) => self.write(link, aoc, control, value)?,
        };
        self.note(&controls);
        Ok(controls)
    }

    fn write(
        &mut self,
        link: &mut dyn Link,
        aoc: bool,
        control: &Control,
        value: &Value,
    ) -> Result<Vec<Value>, Fail> {
        // A write can turn a game mode off, so it was on if it was before.
        let moves = MOVERS.contains(&control.id) || self.gaming(link, aoc);
        let written = controls::set(link, aoc, control, value)?;
        Ok(if moves { controls::read_all(link, aoc) } else { written })
    }

    /// Asked of the monitor only until something has said.
    fn gaming(&mut self, link: &mut dyn Link, aoc: bool) -> bool {
        if !aoc {
            return false;
        }
        *self.gaming.get_or_insert_with(|| {
            let mode = table::find("gameMode").and_then(|control| ddc::get(link, control.code));
            mode.is_some_and(|reading| reading.value != 0)
        })
    }

    fn note(&mut self, controls: &[Value]) {
        if let Some(mode) = controls.iter().find(|control| control["id"] == "gameMode") {
            self.gaming = Some(mode["value"] != "off");
        }
    }
}
