//! Restoring trash items: their origin from the info file (checked to
//! stay where the trash may restore to), the restore target, and dropping
//! the info file once an item left the trash.

use std::path::{Component, Path, PathBuf};

use anyhow::{Result, anyhow};

use super::dirs::{topdir_of, trash_of};
use super::fd_restore::restore_item;
use super::info::parse_info;
use crate::fs::{names, sys};

fn info_path(trash: &Path, item: &Path) -> Option<PathBuf> {
    let name = item.file_name()?.to_str()?;
    Some(trash.join("info").join(format!("{name}.trashinfo")))
}

/// Where `item` came from and when it was deleted.
pub(super) fn origin(item: &Path) -> Result<(PathBuf, i64)> {
    let trash = trash_of(item).ok_or_else(|| anyhow!("{} is not in the trash", item.display()))?;
    let info = info_path(&trash, item).ok_or_else(|| anyhow!("bad trash item"))?;
    let text = std::fs::read_to_string(&info).map_err(|e| sys::io_err(e, &info))?;
    let (path, deleted) = parse_info(&text).ok_or_else(|| anyhow!("{} has no Path", info.display()))?;
    Ok((checked_origin(Path::new(&path), &trash)?, deleted))
}

/// The info file's `Path=` made absolute: relative paths hang off the
/// topdir (or, oddly, the home trash's dir). A path with `..` is refused,
/// and a topdir trash (another mount, whose info files and folders anyone
/// with that device can write) only restores under its own topdir,
/// compared lexically with `.` dropped, and through no symlinked folder
/// on the way (one planted there would lead the restore out).
pub(super) fn checked_origin(path: &Path, trash: &Path) -> Result<PathBuf> {
    if path.components().any(|c| c == Component::ParentDir) {
        return Err(anyhow!("the trash info of {} leads out of its folder (..)", path.display()));
    }
    let topdir = topdir_of(trash);
    let whole = if path.is_absolute() {
        path.to_path_buf()
    } else {
        let base = topdir.clone().or_else(|| trash.parent().map(Path::to_path_buf)).unwrap_or_default();
        base.join(path)
    };
    let whole: PathBuf = whole.components().filter(|c| *c != Component::CurDir).collect();
    if let Some(top) = topdir {
        if whole == top || !whole.starts_with(&top) {
            return Err(anyhow!(
                "{} is outside the drive its trash is on ({})",
                whole.display(),
                top.display()
            ));
        }
        no_symlink_between(&top, &whole)?;
    }
    Ok(whole)
}

/// Every folder that exists from under `top` down to `path`'s parent is a
/// real folder, not a symlink.
fn no_symlink_between(top: &Path, path: &Path) -> Result<()> {
    let mut at = top.to_path_buf();
    let rest = path.parent().and_then(|p| p.strip_prefix(top).ok()).unwrap_or(Path::new(""));
    for part in rest.components() {
        at.push(part);
        match std::fs::symlink_metadata(&at) {
            Ok(m) if m.file_type().is_symlink() => {
                return Err(anyhow!("{} is a link, which a restore never follows", at.display()));
            }
            Ok(_) => {}
            Err(_) => break,
        }
    }
    Ok(())
}

/// Drops the info file of `item` after it left the trash.
pub fn forget(item: &Path) {
    if let Some(info) = trash_of(item).and_then(|trash| info_path(&trash, item)) {
        let _ = std::fs::remove_file(info);
    }
}

/// Where restoring `item` puts it: its origin, or a keep-both name next to
/// it when that is taken.
pub fn restore_target(item: &Path) -> Result<PathBuf> {
    let (origin, _) = origin(item)?;
    let parent = origin.parent().ok_or_else(|| anyhow!("bad origin {}", origin.display()))?;
    if std::fs::symlink_metadata(&origin).is_err() {
        return Ok(origin);
    }
    let name = origin.file_name().and_then(|n| n.to_str()).ok_or_else(|| anyhow!("bad origin"))?;
    let is_dir = std::fs::symlink_metadata(item).is_ok_and(|m| m.is_dir());
    Ok(names::keep_both(parent, name, is_dir))
}

/// Restores `item` into a drive's own folders, through folder fds (see
/// `beneath`): the origin's folders are opened one by one with no link
/// followed, and the item is renamed into the last, to a keep-both name
/// when its own is taken. `None` for the home trash, which restores by
/// path. An error when the drive has swapped a folder or the info file
/// for a link.
pub fn restore_beneath(item: &Path) -> Result<Option<PathBuf>> {
    let trash = trash_of(item).ok_or_else(|| anyhow!("{} is not in the trash", item.display()))?;
    let Some(top) = topdir_of(&trash) else { return Ok(None) };
    restore_item(item, &trash, &top).map(Some)
}
