//! Text scans: a Google Meet link in free text, and the shape of Google
//! Calendar's secret iCal address.

use crate::model::Meet;

const MEET_HOST: &str = "meet.google.com/";
const ICAL_PREFIX: &str = "https://calendar.google.com/calendar/ical/";

/// The first `meet.google.com/xxx-xxxx-xxx` in `text`; `source` is left
/// empty for the caller.
pub fn meet_from_text(text: &str) -> Option<Meet> {
    let lower = text.to_ascii_lowercase();
    let mut rest = lower.as_str();
    while let Some(at) = rest.find(MEET_HOST) {
        rest = &rest[at + MEET_HOST.len()..];
        let code: String = rest.chars().take(12).collect();
        if is_code(&code) && !rest[12.min(rest.len())..].starts_with(|c: char| c.is_ascii_alphanumeric()) {
            return Some(Meet { uri: format!("https://{MEET_HOST}{code}"), code, source: String::new() });
        }
    }
    None
}

/// `abc-defg-hij`: three, four and three lower case letters.
fn is_code(code: &str) -> bool {
    let parts: Vec<&str> = code.split('-').collect();
    parts.len() == 3
        && parts.iter().zip([3, 4, 3]).all(|(p, n)| p.len() == n && p.bytes().all(|b| b.is_ascii_lowercase()))
}

/// `https://calendar.google.com/calendar/ical/<id>/private-<hex>/basic.ics`,
/// `<id>` a percent-encoded email or group calendar id.
pub fn valid_url(url: &str) -> bool {
    let Some(rest) = url.trim().strip_prefix(ICAL_PREFIX) else { return false };
    let parts: Vec<&str> = rest.split('/').collect();
    let [id, key, file] = parts.as_slice() else { return false };
    let id_ok = !id.is_empty()
        && id.bytes().all(|b| b.is_ascii_alphanumeric() || b"%._-+".contains(&b))
        && percent_encoding::percent_decode_str(id).decode_utf8().is_ok_and(|d| d.contains('@'));
    let hex_ok = key
        .strip_prefix("private-")
        .is_some_and(|h| !h.is_empty() && h.bytes().all(|b| b.is_ascii_hexdigit()));
    id_ok && hex_ok && *file == "basic.ics"
}
