//! The IMAP commands the helper builds itself: Gmail searches
//! (X-GM-RAW, non-ASCII as LITERAL- literals), UID sets, and FETCH
//! responses parsed with imap-proto for Gmail's ids and labels.

use anyhow::Result;
use imap_proto::types::{AttributeValue, MessageSection, Response, SectionPath};

use super::{Session, failure};

/// One message of a FETCH response.
#[derive(Clone, Debug, Default)]
pub struct Fetched {
    pub uid: u32,
    pub thread: u64,
    pub id: u64,
    pub flags: Vec<String>,
    pub labels: Vec<String>,
    /// INTERNALDATE, Unix ms.
    pub date: i64,
    pub body: Vec<u8>,
}

impl Fetched {
    pub fn has_flag(&self, flag: &str) -> bool {
        self.flags.iter().any(|f| f.eq_ignore_ascii_case(flag))
    }
}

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

/// Every FETCH response in `data`; anything else is skipped.
pub fn parse(mut data: &[u8]) -> Vec<Fetched> {
    let mut out = Vec::new();
    while !data.is_empty() {
        match imap_proto::parser::parse_response(data) {
            Ok((rest, Response::Fetch(_, attributes))) => {
                let mut fetched = Fetched::default();
                attributes.into_iter().for_each(|a| take(&mut fetched, a));
                if fetched.uid != 0 {
                    out.push(fetched);
                }
                data = rest;
            }
            Ok((rest, _)) => data = rest,
            Err(_) => break,
        }
    }
    out
}

fn take(fetched: &mut Fetched, attribute: AttributeValue) {
    match attribute {
        AttributeValue::Uid(uid) => fetched.uid = uid,
        AttributeValue::GmailThrId(id) => fetched.thread = id,
        AttributeValue::GmailMsgId(id) => fetched.id = id,
        AttributeValue::Flags(flags) => fetched.flags = flags.iter().map(|f| f.to_string()).collect(),
        AttributeValue::GmailLabels(labels) => {
            fetched.labels = labels.iter().map(|l| l.to_string()).collect()
        }
        AttributeValue::InternalDate(date) => {
            fetched.date = chrono::DateTime::parse_from_str(date.trim(), "%d-%b-%Y %H:%M:%S %z")
                .map_or(0, |d| d.timestamp_millis());
        }
        // A header section and a TEXT section (a preview) join into one
        // message, the header first whatever order they came in.
        AttributeValue::BodySection {
            section: Some(SectionPath::Full(MessageSection::Text)),
            data: Some(data),
            ..
        } => {
            fetched.body.extend_from_slice(&data);
        }
        AttributeValue::BodySection { data: Some(data), .. } | AttributeValue::Rfc822(Some(data)) => {
            fetched.body.splice(0..0, data.iter().copied());
        }
        _ => {}
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sets_and_strings() {
        assert_eq!(uid_set(&[9, 1, 2, 3, 7, 10]), "1:3,7,9:10");
        assert_eq!(quote("category:primary"), "\"category:primary\"");
        assert_eq!(quote("from:(josé)"), "{12+}\r\nfrom:(josé)");
        assert_eq!(criteria("UNSEEN", "a \"b\""), "UNSEEN X-GM-RAW {5+}\r\na \"b\"");
        assert_eq!(criteria("", "é"), "CHARSET UTF-8 X-GM-RAW {2+}\r\né");
    }

    #[test]
    fn parses_gmail_fetches() {
        let data = b"* 12 FETCH (UID 40 X-GM-THRID 1790000000000000100 X-GM-MSGID 1790000000000000101 \
X-GM-LABELS (\\Inbox \"Fam&AO0-lia\") FLAGS (\\Seen \\Flagged) INTERNALDATE \"28-Oct-2026 10:00:00 +0000\" \
BODY[]<0> {5}\r\nHello)\r\n* 3 EXPUNGE\r\n";
        let fetched = parse(data);
        assert_eq!(fetched.len(), 1);
        let f = &fetched[0];
        assert_eq!((f.uid, f.thread, f.id), (40, 1_790_000_000_000_000_100, 1_790_000_000_000_000_101));
        assert_eq!(f.labels, ["\\Inbox", "Fam&AO0-lia"]);
        assert!(f.has_flag("\\seen") && f.has_flag("\\Flagged"));
        assert_eq!(f.date, 1_793_181_600_000);
        assert_eq!(f.body, b"Hello");
    }

    #[test]
    fn a_preview_joins_its_header_and_text() {
        let data = b"* 1 FETCH (UID 7 BODY[TEXT]<0> {6}\r\nHello\n \
BODY[HEADER.FIELDS (CONTENT-TYPE)] {28}\r\nContent-Type: text/plain\r\n\r\n)\r\n";
        let fetched = parse(data);
        assert_eq!(fetched[0].body, b"Content-Type: text/plain\r\n\r\nHello\n");
        assert_eq!(crate::mime::preview(&fetched[0].body), "Hello");
    }
}
