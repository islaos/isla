//! Keychron's raw HID: 32 byte reports whose first byte is the command, the
//! same one in the reply.

use std::time::Duration;

use super::{Notice, Read, Wire};

const LEN: usize = 32;

pub struct Raw;

impl Wire for Raw {
    /// `index` is the command; there are no functions. Byte 0 is hidraw's
    /// "no report id".
    fn request(&self, index: u8, _function: u8, params: &[u8]) -> Option<Vec<u8>> {
        let mut report = vec![0, index];
        report.extend_from_slice(params);
        (report.len() <= LEN + 1).then(|| {
            report.resize(LEN + 1, 0);
            report
        })
    }

    fn read(&self, frame: &[u8], index: u8, _function: u8) -> Read {
        match frame.split_first() {
            Some((command, data)) if *command == index => Read::Reply(data.to_vec()),
            _ => Read::Other,
        }
    }

    fn notice(&self, _frame: &[u8]) -> Option<Notice> {
        None
    }

    /// Most firmware has no battery command and stays silent.
    fn patience(&self) -> Duration {
        Duration::from_millis(300)
    }
}
