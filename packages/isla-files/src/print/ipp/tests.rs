//! Round trips and canned server replies for the IPP codec.

use super::*;

#[test]
fn request_round_trip() {
    let mut req =
        Message::request(GET_PRINTER_ATTRIBUTES, 7, Some("ipp://localhost/printers/test"), "tester");
    req.op_attr(Attr::keywords(
        "requested-attributes",
        &["copies-supported", "media-supported", "sides-supported"],
    ));
    req.job_attr(Attr::int("copies", 2));
    req.job_attr(Attr::new("page-ranges", vec![Value::Range(1, 3), Value::Range(5, 5)]));
    req.job_attr(Attr::enumeration("print-quality", 5));
    req.job_attr(Attr::new("flag", vec![Value::Boolean(true)]));
    req.job_attr(Attr::new("res", vec![Value::Resolution(600, 300, 3)]));
    req.data = b"%PDF-1.4".to_vec();
    let bytes = req.encode();
    assert_eq!(&bytes[..8], &[2, 0, 0x00, 0x0B, 0, 0, 0, 7]);
    // The first attribute is attributes-charset right after the group tag.
    assert_eq!(bytes[8], OPERATION);
    assert_eq!(bytes[9], CHARSET);
    let back = Message::decode(&bytes).unwrap();
    assert_eq!(back, req);
    let op = back.group(OPERATION).unwrap();
    assert_eq!(op.strs("requested-attributes").len(), 3);
    assert_eq!(op.str("printer-uri"), Some("ipp://localhost/printers/test"));
}

/// Appends one attribute value the way a server would write it.
fn raw(out: &mut Vec<u8>, tag: u8, name: &str, value: &[u8]) {
    out.push(tag);
    out.extend_from_slice(&(name.len() as u16).to_be_bytes());
    out.extend_from_slice(name.as_bytes());
    out.extend_from_slice(&(value.len() as u16).to_be_bytes());
    out.extend_from_slice(value);
}

#[test]
fn decodes_canned_response() {
    let mut b = vec![1, 1, 0x00, 0x00, 0, 0, 0, 7];
    b.push(OPERATION);
    raw(&mut b, CHARSET, "attributes-charset", b"utf-8");
    raw(&mut b, LANGUAGE, "attributes-natural-language", b"en");
    b.push(PRINTER);
    raw(&mut b, KEYWORD, "sides-supported", b"one-sided");
    raw(&mut b, KEYWORD, "", b"two-sided-long-edge");
    raw(&mut b, KEYWORD, "", b"two-sided-short-edge");
    raw(&mut b, RANGE, "copies-supported", &[0, 0, 0, 1, 0, 0, 0, 99]);
    // media-col-default: a collection with a nested collection.
    raw(&mut b, BEG_COLLECTION, "media-col-default", b"");
    raw(&mut b, 0x4A, "", b"media-size");
    raw(&mut b, BEG_COLLECTION, "", b"");
    raw(&mut b, 0x4A, "", b"x-dimension");
    raw(&mut b, INTEGER, "", &21000i32.to_be_bytes());
    raw(&mut b, END_COLLECTION, "", b"");
    raw(&mut b, 0x4A, "", b"media-source");
    raw(&mut b, KEYWORD, "", b"main");
    raw(&mut b, END_COLLECTION, "", b"");
    raw(&mut b, ENUM, "printer-state", &3i32.to_be_bytes());
    raw(&mut b, BOOLEAN, "printer-is-accepting-jobs", &[1]);
    raw(&mut b, 0x13, "printer-info", b"");
    let mut twl = Vec::new();
    twl.extend_from_slice(&2u16.to_be_bytes());
    twl.extend_from_slice(b"en");
    twl.extend_from_slice(&4u16.to_be_bytes());
    twl.extend_from_slice(b"Desk");
    raw(&mut b, TEXT_WITH_LANGUAGE, "printer-location", &twl);
    b.push(END);

    let msg = Message::decode(&b).unwrap();
    assert!(msg.success());
    assert_eq!(msg.version, (1, 1));
    assert_eq!(msg.request_id, 7);
    let p = msg.group(PRINTER).unwrap();
    assert_eq!(p.strs("sides-supported"), ["one-sided", "two-sided-long-edge", "two-sided-short-edge"]);
    assert_eq!(p.first("copies-supported"), Some(&Value::Range(1, 99)));
    assert_eq!(p.first("media-col-default"), Some(&Value::Collection));
    assert_eq!(p.int("printer-state"), Some(3));
    assert_eq!(p.first("printer-is-accepting-jobs"), Some(&Value::Boolean(true)));
    assert_eq!(p.first("printer-info"), Some(&Value::Other(0x13, vec![])));
    assert_eq!(p.str("printer-location"), Some("Desk"));
    assert!(msg.data.is_empty());
}

#[test]
fn truncated_is_an_error() {
    let bytes = Message::request(GET_JOBS, 1, None, "tester").encode();
    assert!(Message::decode(&bytes[..bytes.len() - 3]).is_err());
}
