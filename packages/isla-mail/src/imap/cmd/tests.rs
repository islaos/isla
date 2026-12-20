//! Tests of the IMAP command builders and the FETCH parser.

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
