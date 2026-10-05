//! File tree primitives shared by the jobs: measuring a tree, deleting one
//! with progress, a rename that never replaces, and a path's name.

use std::io::ErrorKind;
use std::path::Path;

use anyhow::{Result, anyhow};

use super::progress::Run;
use crate::fs::sys;

/// (bytes, files) under `path`, not following symlinks. Directories do
/// not count as files.
pub fn measure(path: &Path) -> (u64, u64) {
    let Ok(meta) = std::fs::symlink_metadata(path) else { return (0, 0) };
    if !meta.is_dir() {
        return (meta.len(), 1);
    }
    let mut total = (0, 0);
    if let Ok(dir) = std::fs::read_dir(path) {
        for entry in dir.flatten() {
            let (bytes, files) = measure(&entry.path());
            total.0 += bytes;
            total.1 += files;
        }
    }
    total
}

pub(super) fn name_of(path: &Path) -> Result<&str> {
    path.file_name().and_then(|n| n.to_str()).ok_or_else(|| anyhow!("bad name: {}", path.display()))
}

/// rename(2) that never replaces an existing target.
pub fn rename_noreplace(from: &Path, to: &Path) -> std::io::Result<()> {
    use std::ffi::CString;
    use std::os::unix::ffi::OsStrExt;
    let c = |p: &Path| {
        CString::new(p.as_os_str().as_bytes()).map_err(|_| std::io::Error::from(ErrorKind::InvalidInput))
    };
    let (from_c, to_c) = (c(from)?, c(to)?);
    // SAFETY: both are valid C strings; AT_FDCWD resolves them like rename.
    let rc = unsafe {
        libc::renameat2(
            libc::AT_FDCWD,
            from_c.as_ptr(),
            libc::AT_FDCWD,
            to_c.as_ptr(),
            libc::RENAME_NOREPLACE,
        )
    };
    if rc == 0 {
        return Ok(());
    }
    let error = std::io::Error::last_os_error();
    match error.raw_os_error() {
        // File systems without RENAME_NOREPLACE: the caller checked already.
        Some(libc::EINVAL) | Some(libc::ENOSYS) => std::fs::rename(from, to),
        _ => Err(error),
    }
}

/// Deletes a tree, counting files on `run` when given (and honoring its
/// cancel flag).
pub(super) fn remove_tree(mut run: Option<&mut Run>, path: &Path) -> Result<()> {
    let meta = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
    if let Some(run) = run.as_deref_mut() {
        run.check()?;
    }
    if meta.is_dir() {
        let children = std::fs::read_dir(path).map_err(|e| sys::io_err(e, path))?;
        for child in children {
            remove_tree(run.as_deref_mut(), &child?.path())?;
        }
        std::fs::remove_dir(path).map_err(|e| sys::io_err(e, path))?;
    } else {
        std::fs::remove_file(path).map_err(|e| sys::io_err(e, path))?;
        if let Some(run) = run {
            run.set_current(path);
            run.add_bytes(meta.len());
            run.file_done();
        }
    }
    Ok(())
}
