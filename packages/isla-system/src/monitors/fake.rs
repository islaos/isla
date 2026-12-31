//! An in-memory AOC monitor speaking DDC/CI, for the sandbox and the tests.

use std::collections::HashMap;
use std::io;
use std::time::Duration;

use super::ddc::{Reading, checksum};
use super::link::Link;

/// Code, value and maximum, as the measured monitors answer them.
const START: [(&[u8], u16, u16); 14] = [
    (&[0x10], 80, 100),
    (&[0x12], 50, 100),
    (&[0x14], 5, 11),
    (&[0x16], 50, 100),
    (&[0x18], 50, 100),
    (&[0x1a], 50, 100),
    (&[0xdc], 0, 16),
    (&[0xf8, 0xe1, 0x12], 0, 7),
    (&[0xf8, 0xe1, 0x51], 0, 3),
    (&[0xf8, 0xe1, 0x57], 10, 20),
    (&[0xf8, 0xe1, 0x58], 50, 100),
    (&[0xf8, 0xe1, 0x59], 0, 3),
    (&[0xf8, 0xe1, 0x5a], 0, 1),
    (&[0xf8, 0xe1, 0x5b], 0, 4),
];

pub struct FakeMonitor {
    pub codes: HashMap<Vec<u8>, Reading>,
    /// Codes whose writes it drops, and whether it answers only brightness
    /// and contrast.
    pub refused: Vec<Vec<u8>>,
    pub basic: bool,
    /// The last reply, replayed for a code it lacks.
    reply: Vec<u8>,
}

impl FakeMonitor {
    pub fn new() -> FakeMonitor {
        let codes =
            START.iter().map(|(code, value, max)| (code.to_vec(), Reading { value: *value, max: *max }));
        FakeMonitor { codes: codes.collect(), refused: Vec::new(), basic: false, reply: vec![0; 11] }
    }

    fn answer(&mut self, code: &[u8]) {
        let Some(reading) = self.codes.get(code) else { return };
        if self.basic && !matches!(code, [0x10 | 0x12]) {
            return;
        }
        let item = if code.len() == 1 { 0 } else { code[code.len() - 1] };
        let mut reply = vec![0x6e, 0x88, 0x02, 0, code[0], item];
        reply.extend_from_slice(&reading.max.to_be_bytes());
        reply.extend_from_slice(&reading.value.to_be_bytes());
        reply.push(checksum(0x50, &reply));
        self.reply = reply;
    }

    fn write(&mut self, code: &[u8], value: u16) {
        if self.refused.iter().any(|refused| refused == code) {
            return;
        }
        let Some(reading) = self.codes.get_mut(code) else { return };
        reading.value = value;
        // Writing a gain moves the preset to user.
        if matches!(code, [0x16 | 0x18 | 0x1a]) {
            self.write(&[0x14], 11);
        }
    }
}

impl Link for FakeMonitor {
    fn send(&mut self, frame: &[u8]) -> io::Result<()> {
        match frame {
            [0x51, _, 0x01, code @ .., _] => self.answer(code),
            [0x51, _, 0x03, code @ .., high, low, _] => {
                self.write(code, u16::from_be_bytes([*high, *low]));
            }
            _ => return Err(io::ErrorKind::InvalidData.into()),
        }
        Ok(())
    }

    fn receive(&mut self, reply: &mut [u8]) -> io::Result<()> {
        let length = reply.len().min(self.reply.len());
        reply[..length].copy_from_slice(&self.reply[..length]);
        Ok(())
    }

    fn pause(&mut self, _: Duration) {}
}
