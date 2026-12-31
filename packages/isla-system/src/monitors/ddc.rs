//! DDC/CI's Get and Set VCP messages: framing, the checks on a reply and the
//! retries a monitor needs.

use std::time::Duration;

use super::link::Link;

/// The monitor's address as written on the wire.
const DESTINATION: u8 = 0x6e;
/// The virtual host address a reply's checksum starts from.
const HOST: u8 = 0x50;
const GET: u8 = 0x01;
const SET: u8 = 0x03;
const TRIES: usize = 5;
const ANSWER: Duration = Duration::from_millis(80);
const REST: Duration = Duration::from_millis(40);

/// A control's current and maximum, as the monitor answered.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Reading {
    pub value: u16,
    pub max: u16,
}

pub fn checksum(seed: u8, bytes: &[u8]) -> u8 {
    bytes.iter().fold(seed, |sum, byte| sum ^ byte)
}

fn frame(operation: u8, code: &[u8], value: &[u8]) -> Vec<u8> {
    let length = 1 + code.len() + value.len();
    let mut frame = vec![0x51, 0x80 | length as u8, operation];
    frame.extend_from_slice(code);
    frame.extend_from_slice(value);
    frame.push(checksum(DESTINATION, &frame));
    frame
}

/// `Some(None)` is the monitor saying it lacks the code; None is a reply not
/// to be trusted: garbage, or the previous one replayed (an unknown code).
fn parse(code: &[u8], reply: &[u8; 11]) -> Option<Option<Reading>> {
    let [DESTINATION, 0x88, 0x02, result, first, item, max_high, max_low, high, low, sum] = *reply else {
        return None;
    };
    // A three byte code is echoed as its first byte and its last (the item).
    let echoed = first == code[0] && (code.len() == 1 || code.last() == Some(&item));
    if !echoed || result > 1 || checksum(HOST, &reply[..10]) != sum {
        return None;
    }
    let max = u16::from_be_bytes([max_high, max_low]);
    Some((result == 0).then(|| Reading { value: u16::from_be_bytes([high, low]), max }))
}

fn ask(link: &mut dyn Link, code: &[u8]) -> Option<Option<Reading>> {
    link.pause(REST);
    link.send(&frame(GET, code, &[])).ok()?;
    link.pause(ANSWER);
    let mut reply = [0; 11];
    link.receive(&mut reply).ok()?;
    parse(code, &reply)
}

/// None when the monitor lacks the control or never answers it well.
pub fn get(link: &mut dyn Link, code: &[u8]) -> Option<Reading> {
    (0..TRIES).find_map(|_| ask(link, code)).flatten()
}

/// Writes until the value reads back, and returns that reading; None when it
/// never does.
pub fn set(link: &mut dyn Link, code: &[u8], value: u16) -> Option<Reading> {
    (0..TRIES).find_map(|_| {
        link.pause(REST);
        let sent = link.send(&frame(SET, code, &value.to_be_bytes())).is_ok();
        link.pause(ANSWER);
        get(link, code).filter(|reading| sent && reading.value == value)
    })
}
