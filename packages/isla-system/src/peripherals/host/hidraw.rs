//! A real `/dev/hidraw*` node.

use std::fs::{File, OpenOptions};
use std::io::{self, Read, Write};
use std::os::fd::{AsRawFd, RawFd};
use std::os::unix::fs::OpenOptionsExt;
use std::path::Path;
use std::time::Duration;

use super::super::wire::Link;

pub struct Hidraw(File);

impl Hidraw {
    pub fn open(path: &Path) -> io::Result<Hidraw> {
        let mut options = OpenOptions::new();
        options.read(true).write(true).custom_flags(libc::O_NONBLOCK);
        options.open(path).map(Hidraw)
    }
}

impl Link for Hidraw {
    fn send(&mut self, report: &[u8]) -> io::Result<()> {
        self.0.write_all(report)
    }

    fn recv(&mut self, timeout: Duration) -> io::Result<Option<Vec<u8>>> {
        let mut pfd = libc::pollfd { fd: self.0.as_raw_fd(), events: libc::POLLIN, revents: 0 };
        let ms = i32::try_from(timeout.as_millis()).unwrap_or(i32::MAX);
        // SAFETY: one valid pollfd for the length given.
        if unsafe { libc::poll(&raw mut pfd, 1, ms) } <= 0 {
            return Ok(None);
        }
        let mut buf = [0u8; 128];
        match self.0.read(&mut buf) {
            Ok(0) => Err(io::ErrorKind::UnexpectedEof.into()),
            Ok(n) => Ok(Some(buf[..n].to_vec())),
            Err(error) if error.kind() == io::ErrorKind::WouldBlock => Ok(None),
            Err(error) => Err(error),
        }
    }

    fn fd(&self) -> Option<RawFd> {
        Some(self.0.as_raw_fd())
    }
}
