//! Restoring one item of a drive's trash through folder fds: the trash,
//! its `files` and `info` folders are opened with no link followed, the
//! `.trashinfo` is read through the `info` fd, and the item is renamed
//! from the `files` fd into the origin's folder fd.

use std::ffi::OsStr;
use std::io::{Error, Result};
use std::os::fd::{AsRawFd, OwnedFd};
use std::path::{Component, Path, PathBuf};

use anyhow::anyhow;

use super::beneath::{c_name, is_dir_at, open_dir_beneath, open_existing, open_sub, read_at};
use super::info::parse_info;
use super::restore::checked_origin;
use crate::fs::names::keep_both_name;

const NO_NOREPLACE: &str = "this drive's file system cannot restore safely (no no-replace rename); \
    move the file out of the trash by hand";
const OTHER_MOUNT: &str = "the restore target is on another mount than the trash; \
    move the file out of the trash by hand";

/// `name` is one plain path component: no `/`, `.`, `..` or empty name.
pub(super) fn check_name(name: &str) -> Result<()> {
    let mut parts = Path::new(name).components();
    match (parts.next(), parts.next()) {
        (Some(Component::Normal(part)), None) if part == OsStr::new(name) => Ok(()),
        _ => Err(Error::from_raw_os_error(libc::EINVAL)),
    }
}

/// Renames `name` of the folder `files` to `new` in `dir`, never replacing:
/// a taken name gets the next keep-both one. Returns the name it ended up
/// with. A file system without no-replace renames or a nested mount fails
/// closed with a message, never an overwrite.
fn rename_into(files: &OwnedFd, name: &str, dir: &OwnedFd, new: &str, is_dir: bool) -> Result<String> {
    let from = c_name(OsStr::new(name))?;
    for step in 0.. {
        let candidate = if step == 0 { new.to_owned() } else { keep_both_name(new, is_dir, step) };
        let to = c_name(OsStr::new(&candidate))?;
        // SAFETY: NUL-terminated names and valid dirfds.
        let rc = unsafe {
            libc::renameat2(
                files.as_raw_fd(),
                from.as_ptr(),
                dir.as_raw_fd(),
                to.as_ptr(),
                libc::RENAME_NOREPLACE,
            )
        };
        if rc == 0 {
            return Ok(candidate);
        }
        let err = Error::last_os_error();
        match err.raw_os_error() {
            Some(libc::EEXIST) => continue,
            Some(libc::EINVAL) => return Err(Error::other(NO_NOREPLACE)),
            Some(libc::EXDEV) => return Err(Error::other(OTHER_MOUNT)),
            _ => return Err(err),
        }
    }
    unreachable!("an unbounded range always finds a free name")
}

/// Renames `name` of `files` to `origin`'s place below the drive's `top`:
/// its folders opened through fds, the name kept-both when taken. Returns
/// the path it now has.
pub(super) fn restore(files: &OwnedFd, name: &str, top: &Path, origin: &Path) -> Result<PathBuf> {
    check_name(name)?;
    let (rel, new) = split_origin(top, origin)?;
    let c = c_name(OsStr::new(name))?;
    let is_dir = is_dir_at(files, &c)?;
    let dir = open_dir_beneath(top, rel)?;
    let new = rename_into(files, name, &dir, new, is_dir)?;
    Ok(top.join(rel).join(new))
}

/// `origin`'s folder relative to `top`, and its file name.
fn split_origin<'a>(top: &'a Path, origin: &'a Path) -> Result<(&'a Path, &'a str)> {
    let parent = origin.parent().unwrap_or(top);
    let rel = parent.strip_prefix(top).map_err(invalid)?;
    let new = origin.file_name().and_then(OsStr::to_str).ok_or_else(|| invalid(()))?;
    Ok((rel, new))
}

/// The item's name, refused unless it is one plain component.
fn item_name(item: &Path) -> anyhow::Result<&str> {
    let name = item.file_name().and_then(OsStr::to_str).ok_or_else(|| bad_item(()))?;
    check_name(name).map_err(bad_item)?;
    Ok(name)
}

fn invalid<E>(_: E) -> Error {
    Error::from_raw_os_error(libc::EINVAL)
}

fn bad_item<E>(_: E) -> anyhow::Error {
    anyhow!("bad trash item")
}

/// Opens `sub` below the trash folder fd, naming it in the error.
fn open_part(trash: &OwnedFd, sub: &str) -> anyhow::Result<OwnedFd> {
    open_sub(trash, sub).map_err(|e| anyhow!("cannot open the trash {sub} folder: {e}"))
}

/// The origin `<name>.trashinfo` in the `info` folder fd records.
fn origin_of(info: &OwnedFd, name: &str, trash: &Path) -> anyhow::Result<PathBuf> {
    let info_name = format!("{name}.trashinfo");
    let text = read_at(info, &info_name).map_err(|e| anyhow!("cannot read {info_name}: {e}"))?;
    let Some((path, _)) = parse_info(&text) else {
        return Err(anyhow!("{info_name} has no Path"));
    };
    checked_origin(Path::new(&path), trash)
}

/// Restores `item` (`<trash>/files/<name>` of the drive at `top`), every
/// folder from `top` down opened with no link followed.
pub(super) fn restore_item(item: &Path, trash: &Path, top: &Path) -> anyhow::Result<PathBuf> {
    let name = item_name(item)?;
    let rel = trash.strip_prefix(top).map_err(bad_item)?;
    let trash_fd = open_existing(top, rel).map_err(|e| anyhow!("cannot open the trash folder: {e}"))?;
    let files = open_part(&trash_fd, "files")?;
    let info = open_part(&trash_fd, "info")?;
    let origin = origin_of(&info, name, trash)?;
    let shown = origin.display().to_string();
    restore(&files, name, top, &origin).map_err(|e| anyhow!("cannot restore into {shown}: {e}"))
}
