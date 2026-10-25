//! Opens the file a tool reads: a regular file only, the same one that was checked.
//!
//! Symlinks are resolved on purpose first (a link to a video gets the
//! video's thumbnail); after that nothing is followed: the type is checked
//! with `fstatat(AT_SYMLINK_NOFOLLOW)` before the open, so a FIFO or device
//! is never opened, and the open (`O_NOFOLLOW`) must land on the same
//! device and inode, or something was swapped in between.

use std::ffi::CString;
use std::fs::File;
use std::io;
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::MetadataExt;
use std::path::Path;

/// `path`, opened read only, close on exec.
pub(super) fn open_input(path: &Path) -> io::Result<OwnedFd> {
    let real = path.canonicalize()?;
    let (Some(dir), Some(name)) = (real.parent(), real.file_name()) else {
        return Err(io::Error::other("not a file"));
    };
    let dir = File::open(dir)?;
    let name = CString::new(name.as_bytes())?;
    // SAFETY: an all-zero stat is a valid out buffer.
    let mut before: libc::stat = unsafe { std::mem::zeroed() };
    // SAFETY: a valid dirfd, a NUL-terminated name and a stat buffer.
    if unsafe { libc::fstatat(dir.as_raw_fd(), name.as_ptr(), &mut before, libc::AT_SYMLINK_NOFOLLOW) } != 0 {
        return Err(io::Error::last_os_error());
    }
    if before.st_mode & libc::S_IFMT != libc::S_IFREG {
        return Err(io::Error::other("not a regular file"));
    }
    let flags = libc::O_RDONLY | libc::O_NOFOLLOW | libc::O_NONBLOCK | libc::O_NOCTTY | libc::O_CLOEXEC;
    // SAFETY: a valid dirfd and NUL-terminated name.
    let fd = unsafe { libc::openat(dir.as_raw_fd(), name.as_ptr(), flags) };
    if fd < 0 {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: openat just returned this fd to us.
    let file = File::from(unsafe { OwnedFd::from_raw_fd(fd) });
    let after = file.metadata()?;
    if !after.is_file() || after.dev() != before.st_dev || after.ino() != before.st_ino {
        return Err(io::Error::other("the file changed while it was opened"));
    }
    Ok(file.into())
}
