//! Logitech's Centurion headset framing: `report [address] length flags
//! feature function|software params`, and the bridge that carries the same
//! through a dongle to the headset.

use super::{Fail, Notice, Read, SOFTWARE_ID, Wire};

const FRAME: usize = 64;

#[derive(Clone, Copy)]
pub struct Centurion {
    /// 0x50 (with a device address) or 0x51.
    pub report: u8,
    pub address: u8,
    /// The dongle's bridge feature; set, every call goes to the headset.
    pub bridge: Option<u8>,
}

impl Centurion {
    fn frame(&self, payload: &[u8]) -> Option<Vec<u8>> {
        let mut out = vec![self.report];
        if self.report == 0x50 {
            out.push(self.address);
        }
        out.push(u8::try_from(payload.len() + 1).ok()?);
        out.push(0);
        out.extend_from_slice(payload);
        (out.len() <= FRAME).then(|| {
            out.resize(FRAME, 0);
            out
        })
    }

    /// The bytes after the flags byte of a frame of ours.
    fn payload<'a>(&self, frame: &'a [u8]) -> Option<&'a [u8]> {
        let start = if self.report == 0x50 { 2 } else { 1 };
        if frame.first() != Some(&self.report) {
            return None;
        }
        let len = usize::from(*frame.get(start)?);
        frame.get(start + 2..start + 1 + len)
    }

    fn bridged(&self, payload: &[u8], bridge: u8, index: u8, mine: u8) -> Read {
        match payload {
            [at, 0x10, _, _, 0, 0xff, feature, data @ ..] if *at == bridge => {
                refusal(*feature, index, data, mine)
            }
            [at, 0x10, _, _, 0, feature, what, data @ ..] if *at == bridge => {
                match (*feature == index && *what == mine, what & 0x0f) {
                    (true, _) => Read::Reply(data.to_vec()),
                    (false, 0) => Read::Notice(Notice::Changed),
                    _ => Read::Other,
                }
            }
            [at, 0x00, ..] if *at == bridge => Read::Notice(Notice::Joined),
            _ => Read::Other,
        }
    }
}

/// `ff feature function|software code`: an error for the request it names.
fn refusal(feature: u8, index: u8, data: &[u8], mine: u8) -> Read {
    match data {
        [what, code, ..] if feature == index && *what == mine => Read::Fail(Fail::Refused(*code)),
        _ => Read::Other,
    }
}

impl Wire for Centurion {
    fn request(&self, index: u8, function: u8, params: &[u8]) -> Option<Vec<u8>> {
        let mine = function << 4 | SOFTWARE_ID;
        let Some(bridge) = self.bridge else {
            return self.frame(&[&[index, mine], params].concat());
        };
        let len = u16::try_from(params.len() + 3).ok()?.to_be_bytes();
        let head = [bridge, 0x10 | SOFTWARE_ID, len[0], len[1], 0, index, mine];
        self.frame(&[&head[..], params].concat())
    }

    fn read(&self, frame: &[u8], index: u8, function: u8) -> Read {
        let mine = function << 4 | SOFTWARE_ID;
        let Some(payload) = self.payload(frame) else { return Read::Other };
        if let Some(bridge) = self.bridge {
            return self.bridged(payload, bridge, index, mine);
        }
        match payload {
            [at, what, data @ ..] if *at == index && *what == mine => Read::Reply(data.to_vec()),
            [0xff, feature, data @ ..] => refusal(*feature, index, data, mine),
            _ => self.notice(frame).map_or(Read::Other, Read::Notice),
        }
    }

    fn notice(&self, frame: &[u8]) -> Option<Notice> {
        let payload = self.payload(frame)?;
        match (self.bridge, payload) {
            (Some(bridge), [at, 0x00, ..]) if *at == bridge => Some(Notice::Joined),
            (Some(bridge), [at, 0x10, _, _, 0, feature, what, ..]) if *at == bridge => {
                (*feature != 0xff && what & 0x0f == 0).then_some(Notice::Changed)
            }
            (None, [at, what, ..]) => (*at != 0xff && what & 0x0f == 0).then_some(Notice::Changed),
            _ => None,
        }
    }
}
