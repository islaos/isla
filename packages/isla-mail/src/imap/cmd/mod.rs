//! The IMAP commands the helper builds itself: Gmail searches
//! (X-GM-RAW, non-ASCII as LITERAL- literals), UID sets, and FETCH
//! responses (see `parse`).

use super::{Session, failure};
use anyhow::Result;

mod parse;

pub use parse::{Fetched, parse};

/// An IMAP string: quoted when plain ASCII, else a non-synchronizing
/// literal (Gmail has LITERAL-).
pub fn quote(text: &str) -> String {
    let plain = text.chars().all(|c| c.is_ascii() && !c.is_ascii_control() && c != '"' && c != '\\');
    if plain { format!("\"{text}\"") } else { format!("{{{}+}}\r\n{text}", text.len()) }
}

/// `1:3,7,9:10` for a set of UIDs.
pub fn uid_set(uids: &[u32]) -> String {
    let mut sorted = uids.to_vec();
    sorted.sort_unstable();
    sorted.dedup();
    let mut parts: Vec<String> = Vec::new();
    let mut i = 0;
    while i < sorted.len() {
        let start = sorted[i];
        while i + 1 < sorted.len() && sorted[i + 1] == sorted[i] + 1 {
            i += 1;
        }
        parts.push(if sorted[i] == start { start.to_string() } else { format!("{start}:{}", sorted[i]) });
        i += 1;
    }
    parts.join(",")
}

/// The search criteria: `criteria` ANDed with a Gmail search, if any.
fn criteria(criteria: &str, gmail: &str) -> String {
    let charset = if gmail.is_ascii() { "" } else { "CHARSET UTF-8 " };
    match (criteria.trim(), gmail.trim()) {
        ("", "") => "ALL".into(),
        (c, "") => c.to_owned(),
        ("", g) => format!("{charset}X-GM-RAW {}", quote(g)),
        (c, g) => format!("{charset}{c} X-GM-RAW {}", quote(g)),
    }
}

/// The UIDs matching, highest first.
pub fn search(s: &mut Session, filter: &str, gmail: &str) -> Result<Vec<u32>> {
    let mut uids: Vec<u32> = s.uid_search(criteria(filter, gmail)).map_err(failure)?.into_iter().collect();
    uids.sort_unstable_by(|a, b| b.cmp(a));
    Ok(uids)
}

/// How many match. (Gmail's ESEARCH answer is beyond the IMAP client's
/// parser, which then loses its place: a plain search it is.)
pub fn count(s: &mut Session, filter: &str, gmail: &str) -> Result<u32> {
    Ok(search(s, filter, gmail)?.len() as u32)
}

/// `UID FETCH set items`, each message parsed.
pub fn fetch(s: &mut Session, uids: &[u32], items: &str) -> Result<Vec<Fetched>> {
    if uids.is_empty() {
        return Ok(Vec::new());
    }
    let data =
        s.run_command_and_read_response(format!("UID FETCH {} {items}", uid_set(uids))).map_err(failure)?;
    Ok(parse(&data))
}

#[cfg(test)]
mod tests;
