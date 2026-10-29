//! Tests of parsing a raw message and building replies and forwards.

use super::compose::{Draft, build, people};
use super::parse;
use crate::model::Person;

const RAW: &str = "From: Ana Lee <ana@x.example>\r\n\
To: Sam <sam@y.example>\r\n\
Subject: Receipt\r\n\
Date: Wed, 28 Oct 2026 10:00:00 +0000\r\n\
Message-ID: <m2@x.example>\r\n\
References: <m1@x.example>\r\n\
List-Unsubscribe: <mailto:u@x.example>, <https://x.example/unsub>\r\n\
MIME-Version: 1.0\r\n\
Content-Type: multipart/mixed; boundary=\"b\"\r\n\
\r\n\
--b\r\n\
Content-Type: multipart/related; boundary=\"r\"\r\n\
\r\n\
--r\r\n\
Content-Type: text/html; charset=utf-8\r\n\
\r\n\
<p>Total <b>$12</b></p><img src=\"cid:logo\"><script>x()</script>\r\n\
--r\r\n\
Content-Type: image/png\r\n\
Content-ID: <logo>\r\n\
Content-Transfer-Encoding: base64\r\n\
\r\n\
iVBORw0KGgo=\r\n\
--r--\r\n\
--b\r\n\
Content-Type: application/pdf; name=\"receipt.pdf\"\r\n\
Content-Disposition: attachment; filename=\"receipt.pdf\"\r\n\
Content-Transfer-Encoding: base64\r\n\
\r\n\
JVBERi0xLjQK\r\n\
--b--\r\n";

fn draft(mode: &str) -> Draft {
    Draft {
        mode: mode.into(),
        to: vec![Person::new("Ana Lee", "ana@x.example")],
        cc: Vec::new(),
        bcc: Vec::new(),
        subject: String::new(),
        text: "Thanks!".into(),
    }
}

#[test]
fn parses_html_cids_attachments_and_unsubscribe() {
    let parsed = parse(RAW.as_bytes(), false).unwrap();
    let m = &parsed.message;
    assert_eq!(m.from, Person::new("Ana Lee", "ana@x.example"));
    assert_eq!(m.date, 1_793_181_600_000);
    assert!(m.html.contains("data:image/png;base64,iVBORw0KGgo="), "{}", m.html);
    assert!(!m.html.contains("script"));
    assert!(m.text.contains("Total"));
    assert_eq!(m.unsubscribe, "https://x.example/unsub");
    let names: Vec<(&str, bool)> = m.attachments.iter().map(|a| (a.mime.as_str(), a.inline)).collect();
    assert_eq!(names, [("image/png", true), ("application/pdf", false)]);
    assert_eq!(m.attachments[1].name, "receipt.pdf");
    assert_eq!(parsed.files[1], b"%PDF-1.4\n");
    assert_eq!(
        (parsed.message_id.as_str(), parsed.references.as_slice()),
        ("<m2@x.example>", &["<m1@x.example>".to_owned()][..])
    );
}

#[test]
fn a_reply_quotes_and_threads() {
    let parsed = parse(RAW.as_bytes(), false).unwrap();
    let me = Person::new("me", "sam@y.example");
    let raw = String::from_utf8(build(&draft("reply"), &me, &parsed).unwrap().formatted()).unwrap();
    assert!(raw.contains("In-Reply-To: <m2@x.example>"), "{raw}");
    assert!(raw.contains("References: <m1@x.example> <m2@x.example>"), "{raw}");
    assert!(raw.contains("Subject: Re: Receipt"));
    assert!(raw.contains("Ana Lee <ana@x.example> wrote:"));
    assert!(raw.contains("> Total"));
    assert!(raw.contains("From: sam@y.example"));
    assert!(!raw.contains("receipt.pdf"));
}

#[test]
fn a_forward_keeps_the_attachments() {
    let parsed = parse(RAW.as_bytes(), false).unwrap();
    let me = Person::new("", "sam@y.example");
    let raw = String::from_utf8(build(&draft("forward"), &me, &parsed).unwrap().formatted()).unwrap();
    assert!(raw.contains("Subject: Fwd: Receipt"));
    assert!(raw.contains("---------- Forwarded message ---------"));
    assert!(raw.contains("filename=\"receipt.pdf\""), "{raw}");
    assert!(raw.contains("%PDF-1.4"), "{raw}");
}

#[test]
fn recipients_take_strings_and_people() {
    let list =
        serde_json::json!(["Bo Ng <bo@z.example>", "cy@z.example", {"name": "Di", "email": "di@z.example"}]);
    let parsed = people(Some(&list)).unwrap();
    assert_eq!(parsed[0], Person::new("Bo Ng", "bo@z.example"));
    assert_eq!(parsed[1], Person::new("", "cy@z.example"));
    assert_eq!(parsed[2].name, "Di");
    assert!(people(Some(&serde_json::json!(["not an address"]))).is_err());
    let none = Draft { to: Vec::new(), ..draft("reply") };
    assert!(build(&none, &Person::new("", "s@y.example"), &parse(RAW.as_bytes(), false).unwrap()).is_err());
}

#[test]
fn big_cid_images_stay_attachments() {
    use base64::Engine;
    let big = base64::engine::general_purpose::STANDARD.encode(vec![0u8; 600 * 1024]);
    let raw = format!(
        "From: a@x.example\r\nSubject: s\r\nMIME-Version: 1.0\r\nContent-Type: multipart/related; boundary=\"r\"\r\n\r\n\
--r\r\nContent-Type: text/html\r\n\r\n<img src=\"cid:big\"><img src=\"cid:small\">\r\n\
--r\r\nContent-Type: image/png\r\nContent-ID: <big>\r\nContent-Transfer-Encoding: base64\r\n\r\n{big}\r\n\
--r\r\nContent-Type: image/png\r\nContent-ID: <small>\r\nContent-Transfer-Encoding: base64\r\n\r\niVBORw0KGgo=\r\n--r--\r\n"
    );
    let m = parse(raw.as_bytes(), false).unwrap().message;
    assert_eq!(m.attachments.iter().map(|a| a.inline).collect::<Vec<_>>(), [false, true]);
    assert_eq!(m.html.matches("data:image/png").count(), 1);
    assert!(m.html.len() < 2000);
}
