//! Reading the inotify events off a round and telling which ones count.

use std::ffi::OsStr;
use std::os::fd::AsRawFd;
use std::os::unix::ffi::OsStrExt;

use super::round::Round;
use crate::camera::watch::events;

impl Round {
    /// Reads off every queued event; true when one counts: on a watch
    /// itself (deleted, moved, unmounted), or on a name its target takes.
    pub(super) fn drain(&self) -> bool {
        let mut counts = false;
        let mut buf = [0u64; 512];
        loop {
            // SAFETY: the buffer is valid for its whole byte length.
            let n = unsafe {
                libc::read(self.inotify.as_raw_fd(), buf.as_mut_ptr().cast(), std::mem::size_of_val(&buf))
            };
            if n <= 0 {
                return counts;
            }
            // SAFETY: u64 has no padding, and u8 has no alignment needs.
            let bytes = unsafe { std::slice::from_raw_parts(buf.as_ptr().cast::<u8>(), n.unsigned_abs()) };
            for (wd, mask, name) in events(bytes) {
                counts |= self.counts(wd, mask, name);
            }
        }
    }

    fn counts(&self, wd: i32, mask: u32, name: &[u8]) -> bool {
        let itself = libc::IN_DELETE_SELF | libc::IN_MOVE_SELF | libc::IN_UNMOUNT | libc::IN_Q_OVERFLOW;
        if mask & itself != 0 || name.is_empty() {
            return true;
        }
        let name = OsStr::from_bytes(name).to_string_lossy();
        self.only.get(&wd).is_none_or(|only| only.is_empty() || only.iter().any(|n| *n == name))
    }
}
