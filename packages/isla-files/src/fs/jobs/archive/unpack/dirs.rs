// Folder entries and their modes.

use super::*;

/// A folder entry: an earlier folder of the name stays, anything else
/// gives way.
pub(super) fn make_dir(target: &Path) -> Result<()> {
    match std::fs::symlink_metadata(target) {
        Ok(meta) if meta.is_dir() => {}
        Ok(_) => {
            clear(target)?;
            std::fs::create_dir(target).map_err(|e| sys::io_err(e, target))?;
        }
        Err(_) => std::fs::create_dir(target).map_err(|e| sys::io_err(e, target))?,
    }
    Ok(())
}

/// Folder modes last, children before parents, so read-only folders could
/// still be filled; the owner keeps rwx to manage them.
pub(super) fn set_dir_modes(mut dirs: Vec<PendingDir>) -> Result<()> {
    dirs.sort_by(|a, b| b.0.cmp(&a.0));
    for (dir, perm, mtime) in dirs {
        std::fs::set_permissions(&dir, std::fs::Permissions::from_mode(perm & 0o777 | 0o700))
            .map_err(|e| sys::io_err(e, &dir))?;
        if let (Some(mtime), Ok(file)) = (mtime, File::open(&dir)) {
            let _ = file.set_times(FileTimes::new().set_modified(mtime));
        }
    }
    Ok(())
}
