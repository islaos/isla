//! Field by field validation of the settings: typed getters that name the
//! bad field, the exe, name and appid rules, and the exceptions list.

use serde_json::{Map, Value};

use super::{Exception, MAX_EXCEPTIONS, MAX_LIMIT};

pub(super) type Fields<'a> = &'a Map<String, Value>;

pub(super) fn object<'a>(value: Option<&'a Value>, field: &str) -> Result<Fields<'a>, String> {
    value.and_then(Value::as_object).ok_or_else(|| format!("{field}: not an object"))
}

pub(super) fn limit(fields: Fields, key: &str, field: &str) -> Result<u32, String> {
    match fields.get(key).and_then(Value::as_u64) {
        Some(n) if n <= MAX_LIMIT => Ok(n as u32),
        _ => Err(format!("{field}: an integer from 0 to {MAX_LIMIT}")),
    }
}

pub(super) fn boolean(fields: Fields, key: &str, field: &str) -> Result<bool, String> {
    fields.get(key).and_then(Value::as_bool).ok_or_else(|| format!("{field}: not a boolean"))
}

/// The one of `allowed` the field holds.
pub(super) fn one_of(
    fields: Fields,
    key: &str,
    field: &str,
    allowed: &[&'static str],
) -> Result<&'static str, String> {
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

pub(super) fn exceptions(value: Option<&Value>) -> Result<Vec<Exception>, String> {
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
