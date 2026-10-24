//! Tests of the request table: dedupe, cap, flood, answers, BlueZ's Cancel and the island going away.

use std::time::{Duration, Instant};

use super::super::flood::DEVICE_COUNT;
use super::*;

const PHONE: &str = "/org/bluez/hci0/dev_AA";
const KEYS: &str = "/org/bluez/hci0/dev_BB";

fn opened(table: &mut Table, kind: Kind, device: &str, now: Instant) -> Opened {
    table.open(kind, device, now).expect("let through").expect("a new request")
}

#[test]
fn a_second_request_from_the_same_device_is_refused() {
    let mut t = Table::default();
    let now = Instant::now();
    opened(&mut t, Kind::Confirm, PHONE, now);
    assert_eq!(t.open(Kind::Confirm, PHONE, now).err(), Some(Refusal::Busy));
    assert_eq!(t.open(Kind::Service, PHONE, now).err(), Some(Refusal::Busy));
}

#[test]
fn a_repeated_display_is_the_same_request() {
    let mut t = Table::default();
    let now = Instant::now();
    opened(&mut t, Kind::DisplayPasskey, KEYS, now);
    assert!(matches!(t.open(Kind::DisplayPasskey, KEYS, now), Ok(None)));
}

#[test]
fn at_most_a_few_wait_at_once() {
    let mut t = Table::default();
    let now = Instant::now();
    for i in 0..MAX_PENDING {
        opened(&mut t, Kind::Confirm, &format!("/org/bluez/hci0/dev_{i}"), now);
    }
    assert_eq!(t.open(Kind::Confirm, KEYS, now).err(), Some(Refusal::Full));
}

#[test]
fn a_flooding_device_never_reaches_the_island() {
    let mut t = Table::default();
    let now = Instant::now();
    for _ in 0..DEVICE_COUNT {
        let (id, _) = opened(&mut t, Kind::Authorize, PHONE, now);
        t.answer(id, Answer::Decline);
    }
    assert_eq!(t.open(Kind::Authorize, PHONE, now).err(), Some(Refusal::Flood));
    assert!(!t.island_pairing(PHONE));
    t.begin_pair(PHONE);
    assert!(t.island_pairing(PHONE));
    assert!(t.open(Kind::Confirm, PHONE, now).is_ok(), "the island's own pairing is let through");
}

#[test]
fn an_answer_reaches_its_request_once() {
    let mut t = Table::default();
    let (id, receiver) = opened(&mut t, Kind::PinCode, PHONE, Instant::now());
    assert_eq!(t.kind(id), Some(Kind::PinCode));
    assert!(t.answer(id, Answer::Accept(Some("0000".into()))));
    assert_eq!(receiver.try_recv(), Ok(Answer::Accept(Some("0000".into()))));
    assert!(!t.answer(id, Answer::Accept(None)), "a second answer finds nothing");
    assert!(!t.answer(id + 1, Answer::Accept(None)), "an unknown id finds nothing");
    assert_eq!(t.kind(id + 1), None);
}

#[test]
fn only_an_explicit_accept_of_the_right_shape_accepts() {
    assert_eq!(decide(Kind::Confirm, Some(true), ""), Ok(Answer::Accept(None)));
    assert_eq!(decide(Kind::Confirm, Some(false), ""), Ok(Answer::Decline));
    assert_eq!(decide(Kind::Confirm, None, ""), Ok(Answer::Decline), "no accept field declines");
    assert_eq!(decide(Kind::Service, Some(true), "123"), Ok(Answer::Accept(None)), "a pin is ignored");
    assert_eq!(decide(Kind::PinCode, Some(true), "0000"), Ok(Answer::Accept(Some("0000".into()))));
    assert!(decide(Kind::PinCode, Some(true), "").is_err());
    assert!(decide(Kind::PinCode, Some(true), "12 34").is_err());
    assert_eq!(decide(Kind::Passkey, Some(true), "012345"), Ok(Answer::Accept(Some("012345".into()))));
    assert!(decide(Kind::Passkey, Some(true), "1234567").is_err());
    assert!(decide(Kind::Passkey, Some(true), "12a4").is_err());
    assert_eq!(decide(Kind::Passkey, Some(false), "junk"), Ok(Answer::Decline), "a decline needs no shape");
}

#[test]
fn bluez_cancel_ends_what_it_waits_on_first() {
    let mut t = Table::default();
    let now = Instant::now();
    let (_, phone) = opened(&mut t, Kind::Confirm, PHONE, now);
    let (_, keys) = opened(&mut t, Kind::DisplayPasskey, KEYS, now);
    t.cancel(now);
    assert_eq!(phone.try_recv(), Ok(Answer::Cancelled));
    assert!(keys.try_recv().is_err(), "the display stays while something waits");
    t.cancel(now);
    assert_eq!(keys.try_recv(), Ok(Answer::Cancelled), "then the display ends");
}

#[test]
fn a_cancel_right_after_a_failed_pairing_is_about_that_pairing() {
    let mut t = Table::default();
    let now = Instant::now();
    opened(&mut t, Kind::Confirm, PHONE, now);
    let (_, keys) = opened(&mut t, Kind::DisplayPasskey, KEYS, now);
    // The phone's Pair fails before BlueZ's Cancel for it arrives.
    t.end_device(PHONE, &Answer::Ended, now);
    t.cancel(now + Duration::from_millis(20));
    assert!(keys.try_recv().is_err(), "the other device's display stays");
    t.cancel(now + CANCEL_GRACE + Duration::from_millis(1));
    assert_eq!(keys.try_recv(), Ok(Answer::Cancelled), "a later Cancel is the display's");
}

#[test]
fn a_finished_pairing_ends_only_its_device() {
    let mut t = Table::default();
    let now = Instant::now();
    let (_, phone) = opened(&mut t, Kind::Confirm, PHONE, now);
    let (_, keys) = opened(&mut t, Kind::DisplayPasskey, KEYS, now);
    t.end_device(KEYS, &Answer::Ended, now);
    assert_eq!(keys.try_recv(), Ok(Answer::Ended));
    assert!(phone.try_recv().is_err());
}

#[test]
fn the_island_going_away_rejects_everything_waiting() {
    let mut t = Table::default();
    let now = Instant::now();
    let (_, phone) = opened(&mut t, Kind::Confirm, PHONE, now);
    let (_, keys) = opened(&mut t, Kind::DisplayPasskey, KEYS, now);
    t.end_all(&Answer::Closed);
    assert_eq!(phone.try_recv(), Ok(Answer::Closed));
    assert_eq!(keys.try_recv(), Ok(Answer::Closed));
    assert_eq!(Answer::Closed.reason(), Some("closed"));
    assert!(t.open(Kind::Confirm, PHONE, now).is_ok(), "nothing left waits");
}
