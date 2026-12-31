//! The fake headset's 0x50 dongle: its own features and the bridge.

use std::collections::VecDeque;

use super::{Answer, Headset};

const ADDRESS: u8 = 0x23;
const BRIDGE: u8 = 3;

/// The dongle's own root and DeviceInfo.
fn own(index: u8, function: u8, p: &[u8]) -> Vec<u8> {
    match (index, function) {
        (0, 0) => match u16::from_be_bytes([p[0], p[1]]) {
            0x0003 => vec![BRIDGE, 0, 1],
            0x0100 => vec![2, 0, 6],
            _ => vec![0, 0, 0],
        },
        (2, 2) => b"\x07SANDBOX".to_vec(),
        _ => vec![1, 0, 0],
    }
}

fn frame(payload: &[u8]) -> Vec<u8> {
    let mut out = vec![0x50, ADDRESS, payload.len() as u8 + 1, 0];
    out.extend_from_slice(payload);
    out.resize(64, 0);
    out
}

impl Answer for Headset {
    fn answer(&mut self, report: &[u8], inbox: &mut VecDeque<Vec<u8>>) {
        let [_, ADDRESS, len, _, at, what, rest @ ..] = report else { return };
        let data = &rest[..usize::from(*len).saturating_sub(3)];
        if *at != BRIDGE {
            let mut params = data.to_vec();
            params.resize(2, 0);
            let reply = own(*at, what >> 4, &params);
            return inbox.push_back(frame(&[&[*at, *what], &reply[..]].concat()));
        }
        let [_, _, _, index, inner, params @ ..] = data else { return };
        inbox.push_back(frame(&[BRIDGE, *what]));
        if !self.asleep {
            let reply = self.run(*index, inner >> 4, params);
            let head = [BRIDGE, 0x10, 0, reply.len() as u8 + 3, 0, *index, *inner];
            inbox.push_back(frame(&[&head[..], &reply].concat()));
        }
    }
}
