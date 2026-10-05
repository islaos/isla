//! Path safety for extraction: entry names made relative and checked, parent
//! folders created without passing through links, and the way cleared for
//! an entry without ever touching what a link points to.

use std::ffi::OsStr;
use std::io::ErrorKind;
use std::os::unix::ffi::OsStrExt;
use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow, bail};

use crate::fs::jobs::name_of;
use crate::fs::sys;

/// An entry name made relative and checked: absolute paths and `..` are
/// refused; empty and `.` parts drop out. `None` is the archive root.
pub(super) fn safe_path(raw: &[u8], archive: &str) -> Result<Option<PathBuf>> {
    let unsafe_path = || anyhow!("“{archive}” holds an unsafe path: {}", String::from_utf8_lossy(raw));
    if raw.starts_with(b"/") {
        return Err(unsafe_path());
    }
    let mut path = PathBuf::new();
    for part in raw.split(|&b| b == b'/') {
        match part {
            b"" | b"." => {}
            b".." => return Err(unsafe_path()),
            part => path.push(OsStr::from_bytes(part)),
        }
    }
    Ok((!path.as_os_str().is_empty()).then_some(path))
}

/// Creates the folders above `rel` inside `root`, refusing to pass through
/// anything that is not a real folder: a symlink an earlier entry made
/// must never carry a later one outside.
pub(super) fn make_parents(root: &Path, rel: &Path, archive: &str) -> Result<()> {
    let mut at = root.to_path_buf();
    let parents: Vec<_> = rel.parent().map(|p| p.components().collect()).unwrap_or_default();
    for part in parents {
        at.push(part);
        match std::fs::symlink_metadata(&at) {
            Ok(meta) if meta.is_dir() => {}
            Ok(_) => bail!("“{archive}” holds an unsafe path: {} goes through a link", rel.display()),
            Err(e) if e.kind() == ErrorKind::NotFound => {
                std::fs::create_dir(&at).map_err(|e| sys::io_err(e, &at))?;
            }
            Err(e) => return Err(sys::io_err(e, &at)),
        }
    }
    Ok(())
}

/// Clears the way for a non-folder entry at `path`: a later entry of the
/// same name replaces an earlier file or link (never what a link points
/// to).
pub(super) fn clear(path: &Path) -> Result<()> {
    match std::fs::symlink_metadata(path) {
        Ok(meta) if meta.is_dir() => bail!("“{}” is both a folder and a file in the archive", name_of(path)?),
        Ok(_) => std::fs::remove_file(path).map_err(|e| sys::io_err(e, path)),
        Err(_) => Ok(()),
    }
}
