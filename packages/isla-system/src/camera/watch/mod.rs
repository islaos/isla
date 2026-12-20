//! inotify on a directory's video device nodes (`video0`, `video1`, ...):
//! every open and close of one, and devices coming and going. Blocks in
//! `read` until something happens, so it costs nothing while no camera
//! moves.

mod events;
#[cfg(test)]
mod tests;

use std::collections::HashMap;
use std::ffi::CString;
use std::io;
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::ffi::OsStrExt;
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

use events::as_bytes;
pub use events::{events, is_video};

/// A burst of events (an app probing every camera, open then close) is
/// one look, taken once the burst has been quiet this long.
const SETTLE: Duration = Duration::from_millis(150);
/// A burst that never goes quiet is looked at after this long anyway.
const SETTLE_MAX: Duration = Duration::from_secs(1);

const DIR_MASK: u32 =
    libc::IN_CREATE | libc::IN_DELETE | libc::IN_MOVED_TO | libc::IN_ATTRIB | libc::IN_ONLYDIR;
const DEVICE_MASK: u32 = libc::IN_OPEN | libc::IN_CLOSE_WRITE | libc::IN_CLOSE_NOWRITE;

pub struct Watch {
    fd: OwnedFd,
    dir: PathBuf,
    dir_wd: i32,
    /// Each watched device by its watch descriptor.
    devices: HashMap<i32, PathBuf>,
}

impl Watch {
    /// Watches `dir` and every video node in it now.
    pub fn new(dir: &Path) -> io::Result<Watch> {
        // SAFETY: a plain syscall; the descriptor is owned right after.
        let raw = unsafe { libc::inotify_init1(libc::IN_CLOEXEC) };
        if raw < 0 {
            return Err(io::Error::last_os_error());
        }
        // SAFETY: `raw` is a fresh descriptor nobody else owns.
        let fd = unsafe { OwnedFd::from_raw_fd(raw) };
        let mut watch = Watch { fd, dir: dir.to_path_buf(), dir_wd: -1, devices: HashMap::new() };
        watch.dir_wd = watch.add(dir, DIR_MASK)?;
        for entry in std::fs::read_dir(dir)?.flatten() {
            if is_video(entry.file_name().as_bytes()) {
                watch.add_device(&entry.path());
            }
        }
        Ok(watch)
    }

    /// The watched devices' paths, as `/proc/<pid>/fd` links name them;
    /// once each, though a replugged node still held under its old inode
    /// has two watches for one path.
    pub fn devices(&self) -> Vec<PathBuf> {
        let mut out: Vec<PathBuf> = self.devices.values().cloned().collect();
        out.sort();
        out.dedup();
        out
    }

    fn add(&self, path: &Path, mask: u32) -> io::Result<i32> {
        let c = CString::new(path.as_os_str().as_bytes()).map_err(io::Error::other)?;
        // SAFETY: `c` is a valid NUL-terminated path for the call.
        let wd = unsafe { libc::inotify_add_watch(self.fd.as_raw_fd(), c.as_ptr(), mask) };
        if wd < 0 { Err(io::Error::last_os_error()) } else { Ok(wd) }
    }

    /// A device without read permission yet (udev sets its ACL just after
    /// creating it) is tried again on its IN_ATTRIB. The same inode gives
    /// back the same watch; a new one (the camera replugged as the same
    /// `videoN` while the old node is still held) gets a watch of its own.
    fn add_device(&mut self, path: &Path) {
        if let Ok(wd) = self.add(path, DEVICE_MASK) {
            self.devices.insert(wd, path.to_path_buf());
        }
    }

    /// Blocks until a device opens, closes, appears or goes, then waits
    /// for the burst to settle.
    pub fn wait(&mut self) -> io::Result<()> {
        while !self.read_events()? {}
        let start = Instant::now();
        while start.elapsed() < SETTLE_MAX && self.readable(SETTLE)? {
            self.read_events()?;
        }
        Ok(())
    }

    fn readable(&self, timeout: Duration) -> io::Result<bool> {
        let mut pfd = libc::pollfd { fd: self.fd.as_raw_fd(), events: libc::POLLIN, revents: 0 };
        let ms = i32::try_from(timeout.as_millis()).unwrap_or(i32::MAX);
        // SAFETY: one valid pollfd for the length given.
        let n = unsafe { libc::poll(&raw mut pfd, 1, ms) };
        match n {
            n if n > 0 => Ok(true),
            0 => Ok(false),
            _ => {
                let error = io::Error::last_os_error();
                if error.kind() == io::ErrorKind::Interrupted { Ok(true) } else { Err(error) }
            }
        }
    }

    /// One blocking read of the queued events; true when any concerned a
    /// video device.
    fn read_events(&mut self) -> io::Result<bool> {
        // Aligned for `inotify_event`; room for many events with names.
        let mut buf = [0u64; 512];
        // SAFETY: the buffer is valid for its whole byte length.
        let n =
            unsafe { libc::read(self.fd.as_raw_fd(), buf.as_mut_ptr().cast(), std::mem::size_of_val(&buf)) };
        if n < 0 {
            let error = io::Error::last_os_error();
            return if error.kind() == io::ErrorKind::Interrupted { Ok(false) } else { Err(error) };
        }
        let bytes = &as_bytes(&buf)[..n.unsigned_abs()];
        let mut relevant = false;
        for (wd, mask, name) in events(bytes) {
            relevant |= self.apply(wd, mask, name);
        }
        Ok(relevant)
    }

    fn apply(&mut self, wd: i32, mask: u32, name: &[u8]) -> bool {
        if wd != self.dir_wd {
            if mask & libc::IN_IGNORED != 0 {
                self.devices.remove(&wd);
            }
            return self.devices.contains_key(&wd) || mask & libc::IN_IGNORED != 0;
        }
        if !is_video(name) {
            return false;
        }
        let path = self.dir.join(std::ffi::OsStr::from_bytes(name));
        if mask & (libc::IN_CREATE | libc::IN_MOVED_TO | libc::IN_ATTRIB) != 0 {
            self.add_device(&path);
        }
        true
    }
}
