// Keeping the copies under their size cap: least recently used go first.

use super::*;

/// Marks a copy as just used: the oldest go first.
pub(super) fn touch(slot: &Path) -> Result<()> {
    File::open(slot)?.set_modified(SystemTime::now())?;
    Ok(())
}

/// Deletes the least recently used copies, never `keep` nor those in
/// `flying`, until they and `keep` with `extra` bytes more fit in
/// `MAX_TOTAL`.
pub(super) fn evict(root: &Path, keep: &Path, extra: u64, flying: &[PathBuf]) -> Result<()> {
    let mut others = Vec::new();
    let mut total = extra + bytes(keep);
    for item in std::fs::read_dir(root)? {
        let item = item?;
        let path = item.path();
        if path == keep {
            continue;
        }
        let size = bytes(&path);
        total += size;
        if flying.contains(&path) {
            continue;
        }
        let used = item.metadata().and_then(|m| m.modified()).unwrap_or(SystemTime::UNIX_EPOCH);
        others.push((used, size, path));
    }
    others.sort();
    for (_, size, path) in others {
        if total <= MAX_TOTAL {
            break;
        }
        let _ = std::fs::remove_dir_all(&path);
        total -= size;
    }
    Ok(())
}

/// Bytes of the files right inside `dir`.
pub(super) fn bytes(dir: &Path) -> u64 {
    let Ok(items) = std::fs::read_dir(dir) else { return 0 };
    items.filter_map(Result::ok).filter_map(|item| item.metadata().ok()).map(|meta| meta.len()).sum()
}
