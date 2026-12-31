//! A mouse at receiver slot 1 with analog buttons and every control.

use std::collections::VecDeque;

use super::Answer;

/// Feature ids by index; the root is index 0.
const FEATURES: [u16; 7] = [0, 0x0005, 0x0003, 0x8100, 0x2202, 0x8061, 0x1b0c];
const BATTERY: u16 = 0x1004;
const NAME: &[u8] = b"Sandbox Mouse";

pub struct Mouse {
    pub asleep: bool,
    /// Reports of other programs put before each reply.
    pub noise: bool,
    pub onboard: u8,
    pub dpi: u16,
    /// On the cable, then through the receiver.
    pub rate: [u8; 2],
    pub buttons: [[u8; 4]; 2],
    pub writes: usize,
}

impl Default for Mouse {
    fn default() -> Mouse {
        let buttons = [[0, 8, 5, 4], [1, 8, 5, 4]];
        Mouse { asleep: false, noise: false, onboard: 1, dpi: 1600, rate: [2, 3], buttons, writes: 0 }
    }
}

impl Mouse {
    fn root(&self, function: u8, params: &[u8]) -> Result<Vec<u8>, u8> {
        if function == 1 {
            return Ok(vec![4, 2, params[2]]);
        }
        let id = u16::from_be_bytes([params[0], params[1]]);
        let index = FEATURES.iter().chain([&BATTERY]).position(|&f| f == id);
        Ok(vec![index.map_or(0, |i| i as u8), 0, 0])
    }

    fn run(&mut self, index: u8, function: u8, p: &[u8]) -> Result<Vec<u8>, u8> {
        let [high, low] = self.dpi.to_be_bytes();
        let reply = match (FEATURES.get(usize::from(index)).copied().unwrap_or(BATTERY), function) {
            (0, _) => return self.root(function, p),
            (0x0005, 0) => vec![NAME.len() as u8],
            (0x0005, 1) => NAME[usize::from(p[0])..].to_vec(),
            (0x0005, 2) => vec![3],
            (0x0003, 0) => vec![2, 0xfa, 0x4e, 0x00, 0x01],
            (0x8100, 2) => vec![self.onboard],
            // 100 to 200 by 1, then to 32000 by 50.
            (0x2202, 2) => vec![0, 0, 0, 0, 100, 0xe0, 1, 0, 200, 0xe0, 50, 0x7d, 0, 0, 0],
            (0x2202, 1) => vec![0, 5, 3],
            (0x2202, 5) => vec![0, high, low, 6, 0x40, high, low, 6, 0x40, 2],
            (0x8061, 1) => vec![0, 0x7f],
            (0x8061, 2) => vec![self.rate[usize::from(p[0])]],
            (0x1b0c, 0) => vec![0, 2, 0x28, 0x14, 0x14, 1],
            (0x1b0c, 2) => self.buttons[usize::from(p[0])].to_vec(),
            (BATTERY, 1) => vec![35, 4, 0],
            _ => return self.write(index, function, p),
        };
        Ok(reply)
    }

    fn write(&mut self, index: u8, function: u8, p: &[u8]) -> Result<Vec<u8>, u8> {
        match (FEATURES.get(usize::from(index)), function) {
            (Some(0x8100), 1) => self.onboard = p[0],
            (Some(0x2202), 6) => self.dpi = u16::from_be_bytes([p[1], p[2]]),
            (Some(0x8061), 3) => self.rate[1] = p[0],
            (Some(0x1b0c), 1) => {
                self.buttons[usize::from(p[0])] = [p[0], p[1], p[2], p[3]];
            }
            // Unknown function.
            _ => return Err(7),
        }
        self.writes += 1;
        Ok(p[..4].to_vec())
    }
}

impl Answer for Mouse {
    fn answer(&mut self, report: &[u8], inbox: &mut VecDeque<Vec<u8>>) {
        let [_, device, index, what, params @ ..] = report else { return };
        if *device != 1 || self.asleep {
            // The receiver's own words for an empty or sleeping slot.
            return inbox.push_back(vec![0x10, *device, 0x8f, *index, *what, 0x09, 0]);
        }
        if self.noise {
            // The kernel's and Solaar's replies to the same question.
            inbox.push_back([&[0x11, 1, *index, what & 0xf0 | 1], &[0xaa; 16][..]].concat());
            inbox.push_back(vec![0x10, 1, 0x8f, *index, what & 0xf0 | 11, 5, 0]);
        }
        let mut reply = match self.run(*index, what >> 4, params) {
            Ok(data) => [&[0x11, 1, *index, *what][..], &data].concat(),
            Err(code) => vec![0x11, 1, 0xff, *index, *what, code],
        };
        reply.resize(20, 0);
        inbox.push_back(reply);
    }
}
