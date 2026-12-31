//! Framing, checksums, garbage, stale replies and writes that need a retry.

use super::super::ddc::{Reading, get, set};
use super::flaky;

const OVERDRIVE: &[u8] = &[0xf8, 0xe1, 0x51];

#[test]
fn frames_carry_their_length_and_checksum() {
    let mut link = flaky();
    assert!(set(&mut link, &[0x10], 40).is_some());
    assert_eq!(link.sent[0], [0x51, 0x84, 0x03, 0x10, 0x00, 0x28, 0x80]);
    assert_eq!(link.sent[1], [0x51, 0x82, 0x01, 0x10, 0xac]);
}

#[test]
fn garbage_then_a_good_reply() {
    let mut link = flaky();
    link.garbage = 4;
    assert_eq!(get(&mut link, OVERDRIVE), Some(Reading { value: 0, max: 3 }));
    assert_eq!(link.sent.len(), 5);
    link.garbage = 5;
    assert_eq!(get(&mut link, OVERDRIVE), None, "five tries, then given up");
}

#[test]
fn the_previous_reply_replayed_is_not_believed() {
    let mut link = flaky();
    link.monitor().codes.remove(&[0xf8, 0xe1, 0x57][..]);
    assert!(get(&mut link, OVERDRIVE).is_some());
    assert_eq!(get(&mut link, &[0xf8, 0xe1, 0x57]), None, "another item of the same code");
    assert_eq!(get(&mut link, &[0x72]), None, "another code");
}

#[test]
fn a_write_is_repeated_until_it_reads_back() {
    let mut link = flaky();
    link.deaf = 2;
    assert!(set(&mut link, OVERDRIVE, 1).is_some());
    assert_eq!(link.writes(), 3);
    link.deaf = 9;
    assert!(set(&mut link, OVERDRIVE, 2).is_none());
    assert_eq!(link.writes(), 8);
}
