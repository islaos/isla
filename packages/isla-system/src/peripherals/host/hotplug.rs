//! inotify on `/dev`: hidraw nodes coming, going or getting their access.

use std::ffi::CString;
use std::io;
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd, RawFd};
use std::os::unix::ffi::OsStrExt;
use std::path::Path;

use crate::camera::watch::events;

const MASK: u32 = libc::IN_CREATE | libc::IN_DELETE | libc::IN_ATTRIB | libc::IN_ONLYDIR;

pub struct Hotplug(OwnedFd);

impl Hotplug {
    pub fn new(dir: &Path) -> io::Result<Hotplug> {
        // SAFETY: a plain syscall; the descriptor is owned right after.
        let raw = unsafe { libc::inotify_init1(libc::IN_CLOEXEC | libc::IN_NONBLOCK) };
        if raw < 0 {
            return Err(io::Error::last_os_error());
        }
        // SAFETY: `raw` is a fresh descriptor nobody else owns.
        let fd = unsafe { OwnedFd::from_raw_fd(raw) };
        let path = CString::new(dir.as_os_str().as_bytes()).map_err(io::Error::other)?;
        // SAFETY: `path` is a valid NUL-terminated path for the call.
        match unsafe { libc::inotify_add_watch(fd.as_raw_fd(), path.as_ptr(), MASK) } {
            wd if wd < 0 => Err(io::Error::last_os_error()),
            _ => Ok(Hotplug(fd)),
        }
    }

    pub fn fd(&self) -> RawFd {
        self.0.as_raw_fd()
    }

    /// Takes the queued events; true when any named a hidraw node.
    pub fn read(&mut self) -> bool {
        let mut buf = [0u8; 4096];
        let mut relevant = false;
        loop {
            // SAFETY: the buffer is valid for its whole length.
            let n = unsafe { libc::read(self.fd(), buf.as_mut_ptr().cast(), buf.len()) };
            let Ok(n @ 1..) = usize::try_from(n) else { return relevant };
            relevant |= events(&buf[..n]).any(|(_, _, name)| name.starts_with(b"hidraw"));
        }
    }
}
