//! The fake keyboard: a K2 HE, as seen through a Keychron Link receiver or
//! on its own cable.

use std::collections::VecDeque;

use super::Answer;

pub struct Keyboard {
    pub connected: bool,
    /// None is Keychron's stock firmware: no answer.
    pub battery: Option<(u8, u8)>,
}

impl Default for Keyboard {
    fn default() -> Keyboard {
        Keyboard { connected: true, battery: Some((64, 0)) }
    }
}

impl Answer for Keyboard {
    fn answer(&mut self, report: &[u8], inbox: &mut VecDeque<Vec<u8>>) {
        let reply = match (report, self.battery) {
            ([0, 0xb2, ..], _) => vec![0xb2, 1, 0x34, 0x34, 0x20, 0x0e, self.connected.into()],
            ([0, 0xa4, ..], Some((percent, status))) if self.connected => {
                vec![0xa4, percent, 0x10, 0x0f, status, 4, 3]
            }
            _ => return,
        };
        let mut frame = reply;
        frame.resize(32, 0);
        inbox.push_back(frame);
    }
}
