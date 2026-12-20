// Tests of http.

use super::*;

#[test]
fn bodies() {
    let plain = b"HTTP/1.1 100 Continue\r\n\r\nHTTP/1.1 200 OK\r\nContent-Length: 3\r\n\r\nabcdef";
    assert_eq!(parse(plain).unwrap().body, b"abc");
    let chunked = b"HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n2\r\nde\r\n0\r\n\r\n";
    assert_eq!(parse(chunked).unwrap().body, b"abcde");
    let created =
        parse(b"HTTP/1.1 201 Created\r\nLocation: /eSCL/ScanJobs/j1\r\nContent-Length: 0\r\n\r\n").unwrap();
    assert_eq!((created.status, created.header("location")), (201, Some("/eSCL/ScanJobs/j1")));
    let denied = parse(b"HTTP/1.1 401 Unauthorized\r\n\r\n").unwrap();
    assert_eq!((denied.status, denied.reason()), (401, "Unauthorized"));
    assert!(parse(b"garbage").is_err());
}

#[test]
fn knows_when_a_reply_is_complete() {
    // A 201 with an empty body is complete before the server closes.
    let created = b"HTTP/1.1 201 Created\r\nLocation: /j1\r\nContent-Length: 0\r\n\r\n";
    assert!(try_parse(created, false).unwrap().is_some());
    assert!(try_parse(&created[..20], false).unwrap().is_none());
    let short = b"HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nab";
    assert!(try_parse(short, false).unwrap().is_none());
    assert!(try_parse(short, true).is_err());
    let chunks = b"HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n";
    assert!(try_parse(chunks, false).unwrap().is_none());
    // No length: the body runs until the server closes.
    let open = b"HTTP/1.1 200 OK\r\n\r\nxyz";
    assert!(try_parse(open, false).unwrap().is_none());
    assert_eq!(try_parse(open, true).unwrap().unwrap().body, b"xyz");
}
