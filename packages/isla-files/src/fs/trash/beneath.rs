//! Folder fd primitives for restoring into a drive, never by name twice.
//!
//! A drive's trash is written by whoever holds the drive, so every folder
//! between its topdir and an item or a restore target may be swapped for a
//! link between a check and the rename. Each one is opened with
//! `openat2(RESOLVE_BENEATH | RESOLVE_NO_SYMLINKS)` relative to the one
//! above, and everything after that goes through those fds.

use std::ffi::{CString, OsStr};
use std::fs::File;
use std::io::{Error, Read, Result};
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd, RawFd};
use std::os::unix::ffi::OsStrExt;
use std::path::{Component, Path};

/// `struct open_how` of openat2(2), which the `libc` crate keeps closed.
#[repr(C)]
struct OpenHow {
    flags: u64,
    mode: u64,
    resolve: u64,
}

pub(super) fn c_name(name: &OsStr) -> Result<CString> {
    CString::new(name.as_bytes()).map_err(|_| Error::from_raw_os_error(libc::EINVAL))
}

/// `name` in the folder `dir` (a plain name, no link followed), opened with
/// `flags`.
fn open_at(dir: RawFd, name: &CString, flags: libc::c_int) -> Result<OwnedFd> {
    let how = OpenHow {
        flags: (flags | libc::O_CLOEXEC) as u64,
        mode: 0,
        resolve: libc::RESOLVE_BENEATH | libc::RESOLVE_NO_SYMLINKS,
    };
    // SAFETY: a valid dirfd, a NUL-terminated name and an open_how of the
    // size passed.
    let fd = unsafe { libc::syscall(libc::SYS_openat2, dir, name.as_ptr(), &how, size_of::<OpenHow>()) };
    if fd < 0 {
        return Err(Error::last_os_error());
    }
    // SAFETY: openat2 just returned this fd to us.
    Ok(unsafe { OwnedFd::from_raw_fd(fd as RawFd) })
}

fn open_below(dir: RawFd, name: &CString) -> Result<OwnedFd> {
    open_at(dir, name, libc::O_RDONLY | libc::O_DIRECTORY)
}

/// The folder `name` in `dir`, no link followed.
pub(super) fn open_sub(dir: &OwnedFd, name: &str) -> Result<OwnedFd> {
    open_below(dir.as_raw_fd(), &c_name(OsStr::new(name))?)
}

/// The text of the file `name` in `dir` (at most 1 MiB), no link followed.
pub(super) fn read_at(dir: &OwnedFd, name: &str) -> Result<String> {
    let flags = libc::O_RDONLY | libc::O_NOFOLLOW | libc::O_NONBLOCK;
    let fd = open_at(dir.as_raw_fd(), &c_name(OsStr::new(name))?, flags)?;
    let mut text = String::new();
    File::from(fd).take(1 << 20).read_to_string(&mut text)?;
    Ok(text)
}

/// Whether `name` in `dir` is a folder, the entry itself (a link is none).
pub(super) fn is_dir_at(dir: &OwnedFd, name: &CString) -> Result<bool> {
    // SAFETY: a zeroed stat is a valid out buffer.
    let mut st: libc::stat = unsafe { std::mem::zeroed() };
    // SAFETY: a valid dirfd, a NUL-terminated name and a stat buffer.
    let rc = unsafe { libc::fstatat(dir.as_raw_fd(), name.as_ptr(), &mut st, libc::AT_SYMLINK_NOFOLLOW) };
    if rc != 0 {
        return Err(Error::last_os_error());
    }
    Ok(st.st_mode & libc::S_IFMT == libc::S_IFDIR)
}

/// The folder `rel` under `top`, made as needed (like `create_dir_all`),
/// reached through no link. An error when a link is in the way.
pub(super) fn open_dir_beneath(top: &Path, rel: &Path) -> Result<OwnedFd> {
    walk(top, rel, true)
}

/// The folder `rel` under `top`, which must exist, reached through no link.
pub(super) fn open_existing(top: &Path, rel: &Path) -> Result<OwnedFd> {
    walk(top, rel, false)
}

fn walk(top: &Path, rel: &Path, make: bool) -> Result<OwnedFd> {
    let flags = libc::O_RDONLY | libc::O_DIRECTORY | libc::O_CLOEXEC;
    let top = c_name(top.as_os_str())?;
    // SAFETY: a NUL-terminated path.
    let fd = unsafe { libc::open(top.as_ptr(), flags) };
    if fd < 0 {
        return Err(Error::last_os_error());
    }
    // SAFETY: open just returned this fd to us.
    let mut dir = unsafe { OwnedFd::from_raw_fd(fd) };
    for part in rel.components() {
        let Component::Normal(part) = part else {
            return Err(Error::from_raw_os_error(libc::EINVAL));
        };
        let name = c_name(part)?;
        dir = match open_below(dir.as_raw_fd(), &name) {
            Err(e) if make && e.raw_os_error() == Some(libc::ENOENT) => {
                // SAFETY: a valid dirfd and NUL-terminated name.
                if unsafe { libc::mkdirat(dir.as_raw_fd(), name.as_ptr(), 0o777) } != 0 {
                    let made = Error::last_os_error();
                    // Someone else made it first: open what is there now.
                    if made.raw_os_error() != Some(libc::EEXIST) {
                        return Err(made);
                    }
                }
                open_below(dir.as_raw_fd(), &name)?
            }
            opened => opened?,
        };
    }
    Ok(dir)
}
