//! HID++ 2.0 long reports: `11 device feature function|software params`.

use super::{Fail, Notice, Read, SOFTWARE_ID, Wire};

const LONG: usize = 20;
/// The device index of a mouse on its own cable.
const CABLE: u8 = 0xff;
/// HID++ 1.0 errors that mean nobody is at that device index.
const ABSENT: [u8; 2] = [0x08, 0x09];

pub struct Hidpp {
    pub device: u8,
}

impl Wire for Hidpp {
    fn request(&self, index: u8, function: u8, params: &[u8]) -> Option<Vec<u8>> {
        let mut report = vec![0x11, self.device, index, function << 4 | SOFTWARE_ID];
        report.extend_from_slice(params);
        (report.len() <= LONG).then(|| {
            report.resize(LONG, 0);
            report
        })
    }

    fn read(&self, frame: &[u8], index: u8, function: u8) -> Read {
        let mine = function << 4 | SOFTWARE_ID;
        match frame {
            [0x10 | 0x11, device, 0xff | 0x8f, at, what, code, ..]
                if *device == self.device && *at == index && *what == mine =>
            {
                let absent = frame[2] == 0x8f && ABSENT.contains(code);
                Read::Fail(if absent { Fail::Offline } else { Fail::Refused(*code) })
            }
            [0x11, device, at, what, data @ ..]
                if *device == self.device && *at == index && *what == mine =>
            {
                Read::Reply(data.to_vec())
            }
            _ => self.notice(frame).map_or(Read::Other, Read::Notice),
        }
    }

    fn notice(&self, frame: &[u8]) -> Option<Notice> {
        match frame {
            // The receiver's connection report; bit 6 set means the link dropped.
            [0x10, device, 0x41, _, info, ..] if *device == self.device => {
                Some(if info & 0x40 == 0 { Notice::Joined } else { Notice::Changed })
            }
            [0x10 | 0x11, device, at, what, ..]
                if *device == self.device && *at < 0x40 && what & 0x0f == 0 =>
            {
                Some(Notice::Changed)
            }
            _ => None,
        }
    }

    fn wireless(&self) -> bool {
        self.device != CABLE
    }
}
