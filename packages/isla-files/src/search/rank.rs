//! Score bonuses that order hits inside their match class: depth, recency,
//! folders, path length and hidden names.

use std::fs::Metadata;
use std::os::unix::fs::MetadataExt;
use std::path::Path;
use std::time::{SystemTime, UNIX_EPOCH};

pub(super) fn unix_now() -> i64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_secs() as i64)
}

/// What lifts a hit inside its class: shallow, recently changed, a folder;
/// long paths and hidden names sink a little. Never more than 115.
pub(super) fn bonus(depth: usize, meta: &Metadata, now: i64, path: &Path, name: &str) -> i64 {
    let depth_bonus = (70 - 10 * depth as i64).clamp(0, 60);
    let age_days = (now - meta.mtime()).max(0) / 86_400;
    let recent = if age_days < 30 { 40 * (30 - age_days) / 30 } else { 0 };
    let folder = if meta.is_dir() { 15 } else { 0 };
    let long = (path.as_os_str().len() as i64 / 10).min(40);
    let hidden = if name.starts_with('.') { 20 } else { 0 };
    depth_bonus + recent + folder - long - hidden
}
