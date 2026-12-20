// The du reply: bytes, files and folders below a path.

use super::*;

/// The `du` reply: bytes, files and folders below `path` (symlinks are
/// counted, not followed).
pub fn du(path: &Path) -> Result<Value> {
    let meta = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
    let mut totals = (0u64, 0u64, 0u64);
    if meta.is_dir() {
        walk(path, &mut totals);
    } else {
        totals = (meta.len(), 1, 0);
    }
    Ok(json!({ "size": totals.0, "files": totals.1, "dirs": totals.2 }))
}

pub(super) fn walk(dir: &Path, totals: &mut (u64, u64, u64)) {
    let Ok(read) = std::fs::read_dir(dir) else { return };
    for item in read.flatten() {
        let Ok(meta) = item.metadata() else { continue };
        if meta.is_dir() {
            totals.2 += 1;
            walk(&item.path(), totals);
        } else {
            totals.0 += meta.len();
            totals.1 += 1;
        }
    }
}
