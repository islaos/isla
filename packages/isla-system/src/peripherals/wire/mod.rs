//! One request and its reply on a hidraw node other programs read and write too.

pub mod centurion;
pub mod hidpp;
pub mod raw;

use std::io;
use std::os::fd::RawFd;
use std::time::{Duration, Instant};

pub use centurion::Centurion;
pub use hidpp::Hidpp;
pub use raw::Raw;

/// The software id in every request. The kernel uses 1 and Solaar 11.
pub const SOFTWARE_ID: u8 = 7;
pub const TIMEOUT: Duration = Duration::from_millis(1500);

/// The raw reports of one node.
pub trait Link: Send {
    fn send(&mut self, report: &[u8]) -> io::Result<()>;
    fn recv(&mut self, timeout: Duration) -> io::Result<Option<Vec<u8>>>;
    /// What the watch polls; None for a fake.
    fn fd(&self) -> Option<RawFd> {
        None
    }
}

#[derive(Debug, PartialEq)]
pub enum Fail {
    /// Nothing answered: asleep, off or unplugged.
    Offline,
    /// The device refused, with its HID++ error code.
    Refused(u8),
    /// A reply shorter than its layout.
    Short,
}

/// Something a device said unasked.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Notice {
    Changed,
    /// The device (re)joined: it may have forgotten what was set.
    Joined,
}

#[derive(Debug, PartialEq)]
pub enum Read {
    Reply(Vec<u8>),
    Fail(Fail),
    Notice(Notice),
    /// Another program's reply, an acknowledgement, anything else.
    Other,
}

/// A protocol's framing.
pub trait Wire: Send {
    fn request(&self, index: u8, function: u8, params: &[u8]) -> Option<Vec<u8>>;
    fn read(&self, frame: &[u8], index: u8, function: u8) -> Read;
    fn notice(&self, frame: &[u8]) -> Option<Notice>;
    /// Reached through a receiver, not its own cable.
    fn wireless(&self) -> bool {
        false
    }
    /// How long a reply may take.
    fn patience(&self) -> Duration {
        TIMEOUT
    }
}

pub struct Session<'a> {
    pub link: &'a mut dyn Link,
    pub wire: &'a dyn Wire,
    /// The strongest notice seen while waiting for replies.
    pub noticed: &'a mut Option<Notice>,
}

impl Session<'_> {
    pub fn call(&mut self, index: u8, function: u8, params: &[u8]) -> Result<Vec<u8>, Fail> {
        let report = self.wire.request(index, function, params).ok_or(Fail::Short)?;
        self.link.send(&report).map_err(|_| Fail::Offline)?;
        let end = Instant::now() + self.wire.patience();
        loop {
            let left = end.saturating_duration_since(Instant::now());
            let frame = self.link.recv(left).map_err(|_| Fail::Offline)?.ok_or(Fail::Offline)?;
            match self.wire.read(&frame, index, function) {
                Read::Reply(data) => return Ok(data),
                Read::Fail(fail) => return Err(fail),
                Read::Notice(notice) => keep(self.noticed, notice),
                Read::Other if left.is_zero() => return Err(Fail::Offline),
                Read::Other => {}
            }
        }
    }

    /// A reply of at least `len` bytes.
    pub fn get<const N: usize>(&mut self, index: u8, function: u8, params: &[u8]) -> Result<[u8; N], Fail> {
        let data = self.call(index, function, params)?;
        data.get(..N).and_then(|head| head.try_into().ok()).ok_or(Fail::Short)
    }

    /// The feature's index and version from the root feature; None when absent.
    pub fn feature(&mut self, id: u16) -> Result<Option<Feature>, Fail> {
        match self.get::<3>(0, 0, &id.to_be_bytes()) {
            Ok([0, ..]) | Err(Fail::Refused(_)) => Ok(None),
            Ok([index, _, version]) => Ok(Some(Feature { index, version })),
            Err(fail) => Err(fail),
        }
    }
}

#[derive(Clone, Copy, Debug)]
pub struct Feature {
    pub index: u8,
    pub version: u8,
}

pub fn keep(slot: &mut Option<Notice>, notice: Notice) {
    if *slot != Some(Notice::Joined) {
        *slot = Some(notice);
    }
}
