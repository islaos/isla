//! Reading recently-used.xbel: each bookmark's href and when it was last
//! used, and the local path behind a `file://` href.

use std::path::PathBuf;

use percent_encoding::percent_decode_str;
use quick_xml::events::{BytesStart, Event};
use quick_xml::reader::Reader;

/// One `<bookmark>`: its href and when it was last modified or visited.
#[derive(Debug, PartialEq)]
pub(super) struct Bookmark {
    pub(super) href: String,
    pub(super) used: i64,
}

pub(super) fn parse_time(value: &str) -> i64 {
    chrono::DateTime::parse_from_rfc3339(value.trim()).map(|t| t.timestamp()).unwrap_or(0)
}

/// The unescaped value of the attribute `key` of `tag`.
pub(super) fn attr(tag: &BytesStart, key: &[u8]) -> Option<String> {
    tag.attributes()
        .flatten()
        .find(|a| a.key.as_ref() == key)
        .and_then(|a| a.unescape_value().ok())
        .map(|v| v.into_owned())
}

/// Every bookmark of an xbel document, newest first.
pub(super) fn parse_xbel(text: &str) -> Vec<Bookmark> {
    let mut reader = Reader::from_str(text);
    let mut out = Vec::new();
    loop {
        match reader.read_event() {
            Ok(Event::Start(tag) | Event::Empty(tag)) if tag.name().as_ref() == b"bookmark" => {
                let Some(href) = attr(&tag, b"href") else { continue };
                let used = [b"modified".as_slice(), b"visited", b"added"]
                    .iter()
                    .filter_map(|k| attr(&tag, k))
                    .map(|v| parse_time(&v))
                    .max()
                    .unwrap_or(0);
                out.push(Bookmark { href, used });
            }
            Ok(Event::Eof) | Err(_) => break,
            _ => {}
        }
    }
    out.sort_by_key(|b| std::cmp::Reverse(b.used));
    out
}

/// The local path of a `file://` href.
pub(super) fn href_path(href: &str) -> Option<PathBuf> {
    let rest = href.strip_prefix("file://")?;
    // `file://host/path` is not ours; `file:///path` has an empty host.
    let path = rest.strip_prefix("localhost").unwrap_or(rest);
    if !path.starts_with('/') {
        return None;
    }
    Some(PathBuf::from(percent_decode_str(path).decode_utf8().ok()?.into_owned()))
}
