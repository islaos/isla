//! Restoring trash items: their origin from the info file, the restore
//! target, and dropping the info file once an item left the trash.

use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow};

use super::dirs::{topdir_of, trash_of};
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
    let path = PathBuf::from(path);
    if path.is_absolute() {
        return Ok((path, deleted));
    }
    // Relative paths hang off the topdir (or, oddly, the home trash's dir).
    let base = topdir_of(&trash).or_else(|| trash.parent().map(Path::to_path_buf)).unwrap_or_default();
    Ok((base.join(path), deleted))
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
