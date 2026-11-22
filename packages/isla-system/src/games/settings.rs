//! The Games settings (`games.json`): the global frame rate limit, the
//! limiter's method, the overlay and the per game exceptions, validated
//! field by field; an error names the field.

use serde_json::{Map, Value, json};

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

type Fields<'a> = &'a Map<String, Value>;

fn object<'a>(value: Option<&'a Value>, field: &str) -> Result<Fields<'a>, String> {
    value.and_then(Value::as_object).ok_or_else(|| format!("{field}: not an object"))
}

fn limit(fields: Fields, key: &str, field: &str) -> Result<u32, String> {
    match fields.get(key).and_then(Value::as_u64) {
        Some(n) if n <= MAX_LIMIT => Ok(n as u32),
        _ => Err(format!("{field}: an integer from 0 to {MAX_LIMIT}")),
    }
}

fn boolean(fields: Fields, key: &str, field: &str) -> Result<bool, String> {
    fields.get(key).and_then(Value::as_bool).ok_or_else(|| format!("{field}: not a boolean"))
}

/// The one of `allowed` the field holds.
fn one_of(fields: Fields, key: &str, field: &str, allowed: &[&'static str]) -> Result<&'static str, String> {
    let text = fields.get(key).and_then(Value::as_str);
    allowed
        .iter()
        .find(|choice| Some(**choice) == text)
        .copied()
        .ok_or_else(|| format!("{field}: one of {}", allowed.join(", ")))
}

fn text<'a>(fields: Fields<'a>, key: &str, field: &str) -> Result<&'a str, String> {
    fields.get(key).and_then(Value::as_str).ok_or_else(|| format!("{field}: not a string"))
}

/// A control character or a bidirectional override or mark.
fn hostile(c: char) -> bool {
    c.is_control()
        || matches!(c, '\u{061c}' | '\u{200e}' | '\u{200f}' | '\u{202a}'..='\u{202e}' | '\u{2066}'..='\u{2069}')
}

pub fn valid_appid(appid: &str) -> bool {
    appid.is_empty() || (appid.len() <= 20 && appid.bytes().all(|b| b.is_ascii_digit()))
}

pub fn valid_name(name: &str) -> bool {
    (1..=120).contains(&name.chars().count()) && !name.chars().any(hostile)
}

/// An exe name that is safe as a file name: 1 to 64 characters, no
/// separator or control character, not hidden, and for Wine without its
/// `.exe` (MangoHud's file names drop it).
pub fn valid_exe(exe: &str, wine: bool) -> bool {
    (1..=64).contains(&exe.chars().count())
        && !exe.starts_with('.')
        && !exe.chars().any(|c| c == '/' || c == '\\' || c.is_control())
        && !(wine && exe.to_ascii_lowercase().ends_with(".exe"))
}

fn exception(value: &Value, at: usize) -> Result<Exception, String> {
    let field = format!("exceptions[{at}]");
    let fields = object(Some(value), &field)?;
    let appid = text(fields, "appid", &format!("{field}.appid"))?;
    if !valid_appid(appid) {
        return Err(format!("{field}.appid: up to 20 digits, or empty"));
    }
    let name = text(fields, "name", &format!("{field}.name"))?;
    if !valid_name(name) {
        return Err(format!("{field}.name: 1 to 120 characters, no control characters"));
    }
    let wine = boolean(fields, "wine", &format!("{field}.wine"))?;
    let exe = text(fields, "exe", &format!("{field}.exe"))?;
    if !valid_exe(exe, wine) {
        return Err(format!(
            "{field}.exe: 1 to 64 characters, no / or \\, not starting with ., without .exe"
        ));
    }
    let limit = limit(fields, "limit", &format!("{field}.limit"))?;
    Ok(Exception { appid: appid.into(), name: name.into(), exe: exe.into(), wine, limit })
}

fn exceptions(value: Option<&Value>) -> Result<Vec<Exception>, String> {
    let list = value.and_then(Value::as_array).ok_or("exceptions: not an array")?;
    if list.len() > MAX_EXCEPTIONS {
        return Err(format!("exceptions: at most {MAX_EXCEPTIONS}"));
    }
    let mut out: Vec<Exception> = Vec::with_capacity(list.len());
    for (at, value) in list.iter().enumerate() {
        let next = exception(value, at)?;
        // Unique by (exe, wine), and by file: `MangoHud.conf` is the global
        // limit's, and a native `wine-X` would be a Wine `X`'s file.
        if next.file() == "MangoHud.conf" || out.iter().any(|seen| seen.file() == next.file()) {
            return Err(format!(
                "exceptions[{at}].exe: another exception (or the global limit) has its file"
            ));
        }
        out.push(next);
    }
    Ok(out)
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
