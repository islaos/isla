//! The controls Isla knows, the only codes ever written: MCCS's own for any
//! brand, and AOC's.

/// A choice's wire value and the word the island gets.
pub type Choices = &'static [(u16, &'static str)];

pub enum Kind {
    Range,
    Toggle,
    Choice(Choices),
}

pub struct Control {
    pub id: &'static str,
    pub code: &'static [u8],
    pub kind: Kind,
    /// Its code or values mean this only on an AOC monitor.
    pub aoc: bool,
}

const fn any(id: &'static str, code: &'static [u8], kind: Kind) -> Control {
    Control { id, code, kind, aoc: false }
}

const fn aoc(id: &'static str, code: &'static [u8], kind: Kind) -> Control {
    Control { id, code, kind, aoc: true }
}

const PRESETS: Choices = &[(1, "srgb"), (5, "k6500"), (6, "k7500"), (8, "k9300"), (11, "user")];
const GAME_MODES: Choices =
    &[(0, "off"), (11, "fps"), (12, "rts"), (13, "racing"), (14, "gamer1"), (15, "gamer2"), (16, "gamer3")];
const OVERDRIVE: Choices = &[(0, "off"), (1, "weak"), (2, "medium"), (3, "strong")];
const LOW_BLUE: Choices = &[(0, "off"), (1, "level1"), (2, "level2"), (3, "level3")];
const COUNTER: Choices =
    &[(0, "off"), (1, "topRight"), (2, "bottomRight"), (3, "bottomLeft"), (4, "topLeft")];

pub static CONTROLS: [Control; 14] = [
    any("brightness", &[0x10], Kind::Range),
    any("contrast", &[0x12], Kind::Range),
    any("colorPreset", &[0x14], Kind::Choice(PRESETS)),
    any("redGain", &[0x16], Kind::Range),
    any("greenGain", &[0x18], Kind::Range),
    any("blueGain", &[0x1a], Kind::Range),
    aoc("gameMode", &[0xdc], Kind::Choice(GAME_MODES)),
    aoc("gamma", &[0xf8, 0xe1, 0x12], Kind::Range),
    aoc("overdrive", &[0xf8, 0xe1, 0x51], Kind::Choice(OVERDRIVE)),
    aoc("gameColor", &[0xf8, 0xe1, 0x57], Kind::Range),
    aoc("shadowControl", &[0xf8, 0xe1, 0x58], Kind::Range),
    aoc("lowBlue", &[0xf8, 0xe1, 0x59], Kind::Choice(LOW_BLUE)),
    aoc("crosshair", &[0xf8, 0xe1, 0x5a], Kind::Toggle),
    aoc("frameCounter", &[0xf8, 0xe1, 0x5b], Kind::Choice(COUNTER)),
];

pub fn find(id: &str) -> Option<&'static Control> {
    offered(true).find(|control| control.id == id)
}

/// The controls to try on a monitor.
pub fn offered(is_aoc: bool) -> impl Iterator<Item = &'static Control> {
    CONTROLS.iter().filter(move |control| is_aoc || !control.aoc)
}
