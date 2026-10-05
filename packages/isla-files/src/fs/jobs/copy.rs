//! Copying one tree with progress: symlinks as links, folders with their
//! mode and times, regular files through copy_file_range or read and write.

use std::fs::{File, FileTimes, Metadata, OpenOptions};
use std::io::{ErrorKind, Read, Write};
use std::os::fd::AsRawFd;
use std::os::unix::fs::{MetadataExt, OpenOptionsExt, PermissionsExt};
use std::path::Path;
use std::time::SystemTime;

use anyhow::Result;

use super::progress::Run;
use crate::fs::sys;

const CHUNK: usize = 4 << 20;

pub(super) fn copy_tree(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
    run.check()?;
    run.set_current(source);
    let kind = meta.file_type();
    if kind.is_symlink() {
        copy_link(run, source, meta, target)?;
    } else if kind.is_dir() {
        copy_dir(run, source, meta, target)?;
    } else if kind.is_file() {
        if let Err(e) = copy_file(run, source, meta, target) {
            let _ = std::fs::remove_file(target);
            return Err(e);
        }
        run.file_done();
    } else {
        // Sockets, pipes and devices are not copied.
        run.file_done();
    }
    Ok(())
}

fn copy_link(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
    let link = std::fs::read_link(source).map_err(|e| sys::io_err(e, source))?;
    std::os::unix::fs::symlink(link, target).map_err(|e| sys::io_err(e, target))?;
    // `measure` counted the link's own size; keep the totals even.
    run.add_bytes(meta.len());
    run.file_done();
    Ok(())
}

fn copy_dir(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
    // Owner rwx while filling it; the real mode is set at the end.
    std::fs::create_dir(target).map_err(|e| sys::io_err(e, target))?;
    std::fs::set_permissions(target, std::fs::Permissions::from_mode(meta.mode() & 0o7777 | 0o700))?;
    let children = std::fs::read_dir(source).map_err(|e| sys::io_err(e, source))?;
    for child in children {
        let child = child?;
        let child_meta = std::fs::symlink_metadata(child.path())?;
        copy_tree(run, &child.path(), &child_meta, &target.join(child.file_name()))?;
    }
    std::fs::set_permissions(target, std::fs::Permissions::from_mode(meta.mode() & 0o7777))?;
    set_times(target, meta);
    Ok(())
}

/// The access and modification times of `meta`, now where unknown.
fn times_of(meta: &Metadata) -> FileTimes {
    FileTimes::new()
        .set_accessed(meta.accessed().unwrap_or(SystemTime::now()))
        .set_modified(meta.modified().unwrap_or(SystemTime::now()))
}

fn set_times(path: &Path, meta: &Metadata) {
    if let Ok(file) = File::open(path) {
        let _ = file.set_times(times_of(meta));
    }
}

fn copy_file(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
    let mut from = File::open(source).map_err(|e| sys::io_err(e, source))?;
    let mut to = OpenOptions::new()
        .write(true)
        .create_new(true)
        .mode(meta.mode() & 0o777)
        .open(target)
        .map_err(|e| sys::io_err(e, target))?;
    // copy_file_range lets the kernel (or a reflinking fs) do the work.
    if !kernel_copy(run, &from, &to, source)? {
        buffered_copy(run, &mut from, &mut to, source, target)?;
    }
    // The umask may have trimmed the mode; setuid bits are not carried.
    to.set_permissions(std::fs::Permissions::from_mode(meta.mode() & 0o777))?;
    to.set_times(times_of(meta))?;
    Ok(())
}

/// Copies with copy_file_range up to the end of `from`. False when the
/// file systems cannot, so the caller goes on with read and write.
fn kernel_copy(run: &mut Run, from: &File, to: &File, source: &Path) -> Result<bool> {
    loop {
        run.check()?;
        // SAFETY: both fds are open for the lifetime of the call; null
        // offsets use and advance the file positions.
        let n = unsafe {
            libc::copy_file_range(
                from.as_raw_fd(),
                std::ptr::null_mut(),
                to.as_raw_fd(),
                std::ptr::null_mut(),
                CHUNK,
                0,
            )
        };
        if n > 0 {
            run.add_bytes(n as u64);
            continue;
        }
        if n == 0 {
            return Ok(true);
        }
        let error = std::io::Error::last_os_error();
        match error.raw_os_error() {
            Some(libc::EXDEV | libc::ENOSYS | libc::EINVAL | libc::EOPNOTSUPP | libc::EPERM) => {
                return Ok(false);
            }
            Some(libc::EINTR) => {}
            _ => return Err(sys::io_err(error, source)),
        }
    }
}

/// Copies the rest of `from` into `to` through a buffer.
fn buffered_copy(run: &mut Run, from: &mut File, to: &mut File, source: &Path, target: &Path) -> Result<()> {
    let mut buf = vec![0u8; 1 << 20];
    loop {
        run.check()?;
        let n = match from.read(&mut buf) {
            Ok(0) => return Ok(()),
            Ok(n) => n,
            Err(e) if e.kind() == ErrorKind::Interrupted => continue,
            Err(e) => return Err(sys::io_err(e, source)),
        };
        to.write_all(&buf[..n]).map_err(|e| sys::io_err(e, target))?;
        run.add_bytes(n as u64);
    }
}
