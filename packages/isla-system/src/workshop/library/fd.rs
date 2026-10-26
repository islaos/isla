//! The library's file opens: directories by path, everything inside an item
//! with `openat` from a directory fd, never following a symlink and never
//! blocking on a FIFO.

use std::ffi::CString;
use std::fs::File;
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::path::Path;

/// The errno of a failed open (EINVAL for a name with a NUL).
pub type Errno = i32;

const DIR_FLAGS: i32 = libc::O_RDONLY | libc::O_DIRECTORY | libc::O_CLOEXEC;
/// A directory inside an item: never a symlink.
pub const SUBDIR: i32 = DIR_FLAGS | libc::O_NOFOLLOW;
/// A file inside an item: never a symlink, never waiting on a FIFO.
pub const FILE: i32 = libc::O_RDONLY | libc::O_NOFOLLOW | libc::O_NONBLOCK | libc::O_CLOEXEC;

fn errno() -> Errno {
    std::io::Error::last_os_error().raw_os_error().unwrap_or(libc::EIO)
}

/// A directory by path (symlinks in it followed: it is the user's library).
pub fn open_dir(path: &Path) -> Result<OwnedFd, Errno> {
    use std::os::unix::ffi::OsStrExt;
    let path = CString::new(path.as_os_str().as_bytes()).map_err(|_| libc::EINVAL)?;
    // SAFETY: a valid C string; the fd returned is owned by nobody else.
    let fd = unsafe { libc::open(path.as_ptr(), DIR_FLAGS) };
    if fd < 0 { Err(errno()) } else { Ok(unsafe { OwnedFd::from_raw_fd(fd) }) }
}

/// `name` (one part, no `/`) under `dir` with `flags`.
pub fn open_at(dir: &OwnedFd, name: &str, flags: i32) -> Result<OwnedFd, Errno> {
    if name.contains('/') {
        return Err(libc::EINVAL);
    }
    let name = CString::new(name).map_err(|_| libc::EINVAL)?;
    // SAFETY: a valid fd and C string; the fd returned is owned by nobody else.
    let fd = unsafe { libc::openat(dir.as_raw_fd(), name.as_ptr(), flags) };
    if fd < 0 { Err(errno()) } else { Ok(unsafe { OwnedFd::from_raw_fd(fd) }) }
}

/// An opened regular file and its size, else None (FIFO, directory, ...).
pub fn regular(fd: OwnedFd) -> Option<(File, u64)> {
    let file = File::from(fd);
    let meta = file.metadata().ok()?;
    meta.is_file().then_some((file, meta.len()))
}

/// Whether `name` under `dir` is a symlink (O_NOFOLLOW with O_DIRECTORY
/// answers ENOTDIR for one, so ENOTDIR alone does not tell).
pub fn is_link(dir: &OwnedFd, name: &str) -> bool {
    let Ok(name) = CString::new(name) else { return false };
    // SAFETY: a valid fd, C string and stat buffer.
    let mut stat: libc::stat = unsafe { std::mem::zeroed() };
    let done = unsafe { libc::fstatat(dir.as_raw_fd(), name.as_ptr(), &mut stat, libc::AT_SYMLINK_NOFOLLOW) };
    done == 0 && stat.st_mode & libc::S_IFMT == libc::S_IFLNK
}
