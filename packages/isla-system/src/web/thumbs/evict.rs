//! The thumbnail cache's eviction: stale `.part` files go, then the oldest
//! thumbs while the cache is over its cap.

use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime};

/// Past HIGH bytes the oldest thumbs go until LOW is left.
const HIGH: u64 = 64 * 1024 * 1024;
const LOW: u64 = 48 * 1024 * 1024;
/// A `.part` this old belongs to nobody.
const STALE: Duration = Duration::from_secs(3600);

/// Deletes stale `.part` files, then the oldest thumbs while the cache is
/// over its cap.
pub fn evict(dir: &Path) {
    let Ok(entries) = std::fs::read_dir(dir) else { return };
    let now = SystemTime::now();
    let mut files = Vec::new();
    for entry in entries.flatten() {
        let Ok(meta) = entry.metadata() else { continue };
        if !meta.is_file() {
            continue;
        }
        let modified = meta.modified().unwrap_or(now);
        let path = entry.path();
        if path.extension().is_some_and(|ext| ext == "part") {
            if now.duration_since(modified).is_ok_and(|age| age > STALE) {
                let _ = std::fs::remove_file(&path);
            }
            continue;
        }
        files.push((path, meta.len(), modified));
    }
    for path in victims(files, HIGH, LOW) {
        let _ = std::fs::remove_file(path);
    }
}

/// The files to delete, oldest first: none while the total is at most
/// `high`, else until at most `low` is left.
fn victims(mut files: Vec<(PathBuf, u64, SystemTime)>, high: u64, low: u64) -> Vec<PathBuf> {
    let mut total: u64 = files.iter().map(|(_, size, _)| size).sum();
    if total <= high {
        return Vec::new();
    }
    files.sort_by_key(|(_, _, modified)| *modified);
    let mut out = Vec::new();
    for (path, size, _) in files {
        if total <= low {
            break;
        }
        total -= size;
        out.push(path);
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn file(name: &str, size: u64, age: u64) -> (PathBuf, u64, SystemTime) {
        (PathBuf::from(name), size, SystemTime::UNIX_EPOCH + Duration::from_secs(1000 - age))
    }

    #[test]
    fn under_the_cap_nothing_goes() {
        let files = vec![file("a", 30, 5), file("b", 34, 1)];
        assert!(victims(files, 64, 48).is_empty());
    }

    #[test]
    fn over_the_cap_the_oldest_go_down_to_the_low_mark() {
        let files = vec![file("new", 20, 1), file("old", 20, 30), file("mid", 20, 10), file("older", 10, 40)];
        let gone: Vec<String> = victims(files, 64, 48).iter().map(|p| p.display().to_string()).collect();
        assert_eq!(gone, ["older", "old"], "70 -> 60 -> 40");
    }
}
