//! The `.trashinfo` format: `Path=` percent-encoded as GLib writes it and
//! `DeletionDate=` in local time.

use percent_encoding::{AsciiSet, NON_ALPHANUMERIC, percent_decode_str, utf8_percent_encode};

/// What `Path=` escapes: everything but unreserved characters and `/`,
/// as GLib writes it.
const PATH_SET: &AsciiSet =
    &NON_ALPHANUMERIC.remove(b'-').remove(b'.').remove(b'_').remove(b'~').remove(b'/');

/// The `.trashinfo` body for `original` (already relative to the topdir
/// for topdir trashes) deleted at `date` (local `YYYY-MM-DDThh:mm:ss`).
pub(super) fn info_text(original: &str, date: &str) -> String {
    let encoded = utf8_percent_encode(original, PATH_SET);
    format!("[Trash Info]\nPath={encoded}\nDeletionDate={date}\n")
}

/// `Path=` (decoded) and `DeletionDate=` as Unix seconds (0 if missing).
pub(super) fn parse_info(text: &str) -> Option<(String, i64)> {
    let mut in_group = false;
    let mut path = None;
    let mut deleted = 0;
    for line in text.lines() {
        let line = line.trim();
        if line.starts_with('[') {
            in_group = line == "[Trash Info]";
            continue;
        }
        if !in_group {
            continue;
        }
        if let Some(value) = line.strip_prefix("Path=") {
            path = Some(percent_decode_str(value).decode_utf8().ok()?.into_owned());
        } else if let Some(value) = line.strip_prefix("DeletionDate=") {
            deleted = parse_date(value).unwrap_or(0);
        }
    }
    path.map(|p| (p, deleted))
}

fn parse_date(value: &str) -> Option<i64> {
    use chrono::TimeZone;
    let naive = chrono::NaiveDateTime::parse_from_str(value.trim(), "%Y-%m-%dT%H:%M:%S").ok()?;
    chrono::Local.from_local_datetime(&naive).earliest().map(|t| t.timestamp())
}
