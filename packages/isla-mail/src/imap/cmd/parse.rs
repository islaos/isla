//! FETCH responses parsed with imap-proto for Gmail's ids and labels.

use imap_proto::types::{AttributeValue, MessageSection, Response, SectionPath};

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
