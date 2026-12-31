//! A fake bus that misbehaves as the measured monitors do.

mod controls;
mod ddc;
mod session;
mod sysfs;

use std::io;
use std::time::Duration;

use super::fake::FakeMonitor;
use super::link::Link;

#[derive(Default)]
struct Flaky {
    monitor: Option<FakeMonitor>,
    /// Replies turned to garbage before a good one.
    garbage: usize,
    /// Writes dropped on the floor.
    deaf: usize,
    sent: Vec<Vec<u8>>,
}

fn flaky() -> Flaky {
    Flaky { monitor: Some(FakeMonitor::new()), ..Flaky::default() }
}

impl Flaky {
    fn monitor(&mut self) -> &mut FakeMonitor {
        self.monitor.as_mut().unwrap()
    }

    fn writes(&self) -> usize {
        self.sent.iter().filter(|frame| frame[2] == 0x03).count()
    }
}

impl Link for Flaky {
    fn send(&mut self, frame: &[u8]) -> io::Result<()> {
        self.sent.push(frame.to_vec());
        if frame[2] == 0x03 && self.deaf > 0 {
            self.deaf -= 1;
            return Ok(());
        }
        self.monitor().send(frame)
    }

    fn receive(&mut self, reply: &mut [u8]) -> io::Result<()> {
        self.monitor().receive(reply)?;
        if self.garbage > 0 {
            self.garbage -= 1;
            reply[..5].copy_from_slice(&[0x01, 0xf8, 0xe1, 0x51, 0xf2]);
        }
        Ok(())
    }

    fn pause(&mut self, _: Duration) {}
}
