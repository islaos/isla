//! The Games settings (`games.json`): the global frame rate limit, the
//! limiter's method, the overlay and the per game exceptions, validated
//! field by field; an error names the field.

mod valid;

use serde_json::{Value, json};

use valid::{boolean, exceptions, limit, object, one_of};

pub use valid::valid_exe;

pub const MAX_LIMIT: u64 = 1000;
pub const MAX_EXCEPTIONS: usize = 64;
const PRESETS: [&str; 3] = ["fps", "compact", "detailed"];
const POSITIONS: [&str; 4] = ["top-left", "top-right", "bottom-left", "bottom-right"];
const METHODS: [&str; 2] = ["early", "late"];

#[derive(Clone, Debug, PartialEq)]
pub struct Overlay {
    pub shown: bool,
    pub preset: &'static str,
    pub position: &'static str,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Exception {
    pub appid: String,
    pub name: String,
    /// The exe's name, without `.exe` for a Wine game.
    pub exe: String,
    pub wine: bool,
    pub limit: u32,
}

impl Exception {
    /// The MangoHud config file this exception is written to.
    pub fn file(&self) -> String {
        if self.wine { format!("wine-{}.conf", self.exe) } else { format!("{}.conf", self.exe) }
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct Settings {
    pub limit: u32,
    pub method: &'static str,
    pub overlay: Overlay,
    pub exceptions: Vec<Exception>,
}

impl Default for Settings {
    fn default() -> Settings {
        Settings {
            limit: 0,
            method: "early",
            overlay: Overlay { shown: true, preset: "detailed", position: "top-left" },
            exceptions: Vec::new(),
        }
    }
}

impl Settings {
    /// The settings in `value`, every field required; Err names the first
    /// bad field.
    pub fn parse(value: &Value) -> Result<Settings, String> {
        let fields = object(Some(value), "settings")?;
        let overlay = object(fields.get("overlay"), "overlay")?;
        Ok(Settings {
            limit: limit(fields, "limit", "limit")?,
            method: one_of(fields, "method", "method", &METHODS)?,
            overlay: Overlay {
                shown: boolean(overlay, "shown", "overlay.shown")?,
                preset: one_of(overlay, "preset", "overlay.preset", &PRESETS)?,
                position: one_of(overlay, "position", "overlay.position", &POSITIONS)?,
            },
            exceptions: exceptions(fields.get("exceptions"))?,
        })
    }

    pub fn to_json(&self) -> Value {
        let exceptions: Vec<Value> = self
            .exceptions
            .iter()
            .map(|e| json!({ "appid": e.appid, "name": e.name, "exe": e.exe, "wine": e.wine, "limit": e.limit }))
            .collect();
        json!({
            "limit": self.limit,
            "method": self.method,
            "overlay": { "shown": self.overlay.shown, "preset": self.overlay.preset,
                         "position": self.overlay.position },
            "exceptions": exceptions,
        })
    }
}
