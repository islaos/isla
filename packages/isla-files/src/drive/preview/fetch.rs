//! `driveFetch`: Drive files copied into `$XDG_RUNTIME_DIR/isla/drive-preview/`
//! for viewers that only open files (PDFs), one folder per path and
//! modification time, at most 64 MiB a file and 256 MiB in all; copies of
//! different files run at once, a second fetch of one being copied waits.

use std::fs::{DirBuilder, File};
use std::os::unix::fs::{DirBuilderExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::sync::{Condvar, Mutex, MutexGuard};
use std::time::SystemTime;

use anyhow::Result;
use md5::{Digest, Md5};

use super::super::path::DrivePath;
use super::super::rclone::Failure;
use crate::fs::sys::lock;

pub const MAX_FILE: u64 = 64 << 20;
pub const MAX_TOTAL: u64 = 256 << 20;

/// The folders of the copies being made; their files are not there yet.
static FLYING: Mutex<Vec<PathBuf>> = Mutex::new(Vec::new());
/// Wakes the fetches waiting for one of them.
static LANDED: Condvar = Condvar::new();

/// The copies' folder: in memory under `$XDG_RUNTIME_DIR`, else the cache.
pub fn dir() -> PathBuf {
    let absolute = |key| std::env::var_os(key).map(PathBuf::from).filter(|p| p.is_absolute());
    let base = absolute("XDG_RUNTIME_DIR")
        .or_else(|| absolute("XDG_CACHE_HOME"))
        .unwrap_or_else(|| crate::entry::home().join(".cache"));
    base.join("isla/drive-preview")
}

/// Deletes every copy (the core's start).
pub fn clear(root: &Path) {
    let _ = std::fs::remove_dir_all(root);
}

/// What is known of the file (the listing cache, else `lsjson --stat`):
/// its size (0 for Google's documents) and modification time.
pub struct Known {
    pub size: i64,
    pub mtime: i64,
}

/// A copy being made: off the list, and its waiters woken, when dropped.
struct Flight<'a>(&'a Path);

impl Drop for Flight<'_> {
    fn drop(&mut self) {
        lock(&FLYING).retain(|slot| slot != self.0);
        LANDED.notify_all();
    }
}

/// The local copy of `path` under `root`, made by `copy` (given the file
/// to write, which it must stop past `MAX_FILE`). A size past the limit is
/// refused before copying and a copy of the same time is reused. Only
/// the bookkeeping holds the lock; the copy runs outside it.
pub fn fetch(
    root: &Path,
    path: &DrivePath,
    known: &Known,
    copy: &dyn Fn(&Path) -> Result<()>,
) -> Result<PathBuf> {
    let size = u64::try_from(known.size).unwrap_or(0);
    if size > MAX_FILE {
        return Err(Failure::TooBig.into());
    }
    DirBuilder::new().recursive(true).mode(0o700).create(root)?;
    std::fs::set_permissions(root, std::fs::Permissions::from_mode(0o700))?;
    let slot = root.join(key(path, known.mtime));
    let file = slot.join(path.name());
    {
        let mut flying = landed(&slot);
        if file.is_file() {
            touch(&slot)?;
            return Ok(file);
        }
        evict(root, &slot, size, &flying)?;
        let _ = std::fs::remove_dir_all(&slot);
        DirBuilder::new().mode(0o700).create(&slot)?;
        flying.push(slot.clone());
    }
    let flight = Flight(&slot);
    let copied = copy(&file).and_then(|()| Ok(std::fs::metadata(&file)?.len()));
    let landed = {
        let flying = lock(&FLYING);
        match copied {
            Ok(size) if size <= MAX_FILE => evict(root, &slot, 0, &flying).map(|()| file),
            Ok(_) => Err(Failure::TooBig.into()),
            Err(error) => Err(error),
        }
    };
    if landed.is_err() {
        let _ = std::fs::remove_dir_all(&slot);
    }
    drop(flight);
    landed
}

/// The lock on the copies in flight, once `slot` is not one of them.
fn landed(slot: &Path) -> MutexGuard<'static, Vec<PathBuf>> {
    let mut flying = lock(&FLYING);
    while flying.iter().any(|other| other == slot) {
        flying = LANDED.wait(flying).unwrap_or_else(|poisoned| poisoned.into_inner());
    }
    flying
}

/// The folder name of a path at a modification time.
fn key(path: &DrivePath, mtime: i64) -> String {
    let digest = Md5::digest(format!("{path}\n{mtime}").as_bytes());
    digest.iter().map(|b| format!("{b:02x}")).collect()
}

/// Marks a copy as just used: the oldest go first.
fn touch(slot: &Path) -> Result<()> {
    File::open(slot)?.set_modified(SystemTime::now())?;
    Ok(())
}

/// Deletes the least recently used copies, never `keep` nor those in
/// `flying`, until they and `keep` with `extra` bytes more fit in
/// `MAX_TOTAL`.
fn evict(root: &Path, keep: &Path, extra: u64, flying: &[PathBuf]) -> Result<()> {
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
fn bytes(dir: &Path) -> u64 {
    let Ok(items) = std::fs::read_dir(dir) else { return 0 };
    items.filter_map(Result::ok).filter_map(|item| item.metadata().ok()).map(|meta| meta.len()).sum()
}
