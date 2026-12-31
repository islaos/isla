//! Framing, other programs' replies, errors and descriptors.

use crate::peripherals::control::{Control, Kind};
use crate::peripherals::host::{bus, parse};
use crate::peripherals::wire::{Centurion, Fail, Hidpp, Notice, Read, Wire};
use serde_json::json;

#[test]
fn hidpp_frames_a_long_request_and_matches_only_its_own_reply() {
    let wire = Hidpp { device: 1 };
    let request = wire.request(9, 5, &[2]).unwrap();
    assert_eq!(request[..5], [0x11, 1, 9, 0x57, 2]);
    assert_eq!(request.len(), 20);
    assert_eq!(wire.read(&[0x11, 1, 9, 0x57, 4], 9, 5), Read::Reply(vec![4]));
    for theirs in [[0x11, 1, 9, 0x51, 4], [0x11, 2, 9, 0x57, 4], [0x11, 1, 8, 0x57, 4]] {
        assert_eq!(wire.read(&theirs, 9, 5), Read::Other, "{theirs:?}");
    }
}

#[test]
fn hidpp_reads_errors_and_notices() {
    let wire = Hidpp { device: 1 };
    let refused = wire.read(&[0x11, 1, 0xff, 9, 0x57, 2], 9, 5);
    assert_eq!(refused, Read::Fail(Fail::Refused(2)));
    assert_eq!(wire.read(&[0x10, 1, 0x8f, 9, 0x57, 9, 0], 9, 5), Read::Fail(Fail::Offline));
    assert_eq!(wire.notice(&[0x10, 1, 0x41, 4, 0x02, 0xbd, 0x40]), Some(Notice::Joined));
    assert_eq!(wire.notice(&[0x10, 1, 0x41, 4, 0x42, 0xbd, 0x40]), Some(Notice::Changed));
    assert_eq!(wire.notice(&[0x11, 1, 6, 0x00, 80]), Some(Notice::Changed));
    assert_eq!(wire.notice(&[0x11, 1, 6, 0x0b, 80]), None, "Solaar's reply");
}

#[test]
fn centurion_frames_a_bridged_request_and_reads_its_event() {
    let wire = Centurion { report: 0x50, address: 0x23, bridge: Some(3) };
    let request = wire.request(8, 1, &[5]).unwrap();
    assert_eq!(request[..12], [0x50, 0x23, 9, 0, 3, 0x17, 0, 4, 0, 8, 0x17, 5]);
    assert_eq!(request.len(), 64);
    let frame = |payload: &[u8]| [&[0x50, 0x23, payload.len() as u8 + 1, 0], payload].concat();
    assert_eq!(wire.read(&frame(&[3, 0x17]), 8, 1), Read::Other, "the acknowledgement");
    let reply = frame(&[3, 0x10, 0, 4, 0, 8, 0x17, 1]);
    assert_eq!(wire.read(&reply, 8, 1), Read::Reply(vec![1]));
    let theirs = frame(&[3, 0x10, 0, 4, 0, 8, 0x1b, 1]);
    assert_eq!(wire.read(&theirs, 8, 1), Read::Other);
    let error = frame(&[3, 0x10, 0, 5, 0, 0xff, 8, 0x17, 3]);
    assert_eq!(wire.read(&error, 8, 1), Read::Fail(Fail::Refused(3)));
    let event = frame(&[3, 0x10, 0, 4, 0, 8, 0x00, 1]);
    assert_eq!(wire.notice(&event), Some(Notice::Changed));
}

#[test]
fn only_vendor_descriptors_count() {
    let hidpp = [0x06, 0x00, 0xff, 0x85, 0x11, 0x81, 0x00];
    let headset = [0x06, 0xa0, 0xff, 0x85, 0x50, 0x81, 0x02];
    assert_eq!(parse(&hidpp), [(0xff00, 0x11)]);
    assert!(bus(&hidpp, "x").is_some());
    assert!(bus(&headset, "Logitech G1 - Wireless Mode").is_some());
    assert!(bus(&[0x05, 0x01, 0x85, 0x11], "x").is_none(), "a desktop page");
    assert!(bus(&[0x06, 0x00], "x").is_none(), "cut short");
}

#[test]
fn a_control_takes_only_what_it_reports() {
    let range = Control::range("autoSleep", 30, 0, 255);
    assert!(range.accepts(&json!(0)) && !range.accepts(&json!(256)) && !range.accepts(&json!(1.5)));
    let choices = vec!["hz500".to_string()];
    let choice = Control::new("reportRate", Kind::Choice { value: "hz500".into(), choices });
    assert!(choice.accepts(&json!("hz500")) && !choice.accepts(&json!("hz1000")));
    let bands = Kind::Bands { values: vec![0, 0], min: -6, max: 6, labels: vec![] };
    let bands = Control::new("equalizer", bands);
    assert!(bands.accepts(&json!([6, -6])));
    assert!(!bands.accepts(&json!([0])) && !bands.accepts(&json!([0, 7])));
}
