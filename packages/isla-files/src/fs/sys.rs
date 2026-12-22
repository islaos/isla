//! Small system helpers shared by the fs modules: XDG base directories,
//! statvfs, access(2), /proc/self/mountinfo and readable io errors.

use std::ffi::CString;
use std::io;
use std::os::unix::ffi::OsStrExt;
use std::path::{Path, PathBuf};

use crate::entry::home;

fn env_dir(key: &str) -> Option<PathBuf> {
    // The spec ignores relative values.
    std::env::var_os(key).map(PathBuf::from).filter(|p| p.is_absolute())
}

pub fn data_home() -> PathBuf {
    env_dir("XDG_DATA_HOME").unwrap_or_else(|| home().join(".local/share"))
}

pub fn config_home() -> PathBuf {
    env_dir("XDG_CONFIG_HOME").unwrap_or_else(|| home().join(".config"))
}

pub fn state_home() -> PathBuf {
    env_dir("XDG_STATE_HOME").unwrap_or_else(|| home().join(".local/state"))
}

pub fn data_dirs() -> Vec<PathBuf> {
    let raw = std::env::var("XDG_DATA_DIRS").unwrap_or_default();
    let dirs: Vec<PathBuf> = raw.split(':').filter(|s| s.starts_with('/')).map(PathBuf::from).collect();
    if dirs.is_empty() { vec![PathBuf::from("/usr/local/share"), PathBuf::from("/usr/share")] } else { dirs }
}

pub fn config_dirs() -> Vec<PathBuf> {
    let raw = std::env::var("XDG_CONFIG_DIRS").unwrap_or_default();
    let dirs: Vec<PathBuf> = raw.split(':').filter(|s| s.starts_with('/')).map(PathBuf::from).collect();
    if dirs.is_empty() { vec![PathBuf::from("/etc/xdg")] } else { dirs }
}

pub fn uid() -> u32 {
    // SAFETY: getuid has no failure mode and touches no memory.
    unsafe { libc::getuid() }
}

/// Locks `mutex`, carrying on through poisoning: a panicked holder leaves
/// plain data behind, never a broken invariant worth dying for.
pub fn lock<T>(mutex: &std::sync::Mutex<T>) -> std::sync::MutexGuard<'_, T> {
    mutex.lock().unwrap_or_else(std::sync::PoisonError::into_inner)
}

fn cpath(path: &Path) -> io::Result<CString> {
    CString::new(path.as_os_str().as_bytes()).map_err(|_| io::Error::from(io::ErrorKind::InvalidInput))
}

/// (free bytes for unprivileged users, total bytes) of the file system
/// holding `path`; zeros when it cannot be asked.
pub fn space(path: &Path) -> (u64, u64) {
    if let Some(fake) = fake_space() {
        return fake;
    }
    let Ok(c) = cpath(path) else { return (0, 0) };
    let mut st: libc::statvfs = unsafe { std::mem::zeroed() };
    // SAFETY: `c` is a valid C string and `st` a writable statvfs.
    if unsafe { libc::statvfs(c.as_ptr(), &mut st) } != 0 {
        return (0, 0);
    }
    let unit = st.f_frsize as u64;
    (st.f_bavail as u64 * unit, st.f_blocks as u64 * unit)
}

/// `ISLA_FILES_FAKE_SPACE` ("<free>:<total>" bytes): the invented disk of the
/// UI checks, so their shots show nothing of the host's.
pub fn fake_space() -> Option<(u64, u64)> {
    let raw = std::env::var("ISLA_FILES_FAKE_SPACE").ok()?;
    let (free, total) = raw.split_once(':')?;
    Some((free.parse().ok()?, total.parse().ok()?))
}

/// Whether this user may create files in `path` (access(2), so ACLs and
/// read-only mounts count).
pub fn writable(path: &Path) -> bool {
    let Ok(c) = cpath(path) else { return false };
    // SAFETY: `c` is a valid C string.
    unsafe { libc::access(c.as_ptr(), libc::W_OK) == 0 }
}

/// An io error as the user reads it: "Permission denied", without Rust's
/// "(os error 13)" tail.
pub fn io_msg(error: &io::Error) -> String {
    let text = error.to_string();
    match text.find(" (os error ") {
        Some(at) => text[..at].to_owned(),
        None => text,
    }
}

/// `anyhow` error for an io failure on `path`, readable in the UI.
pub fn io_err(error: io::Error, path: &Path) -> anyhow::Error {
    let name = path.file_name().map(|n| n.to_string_lossy()).unwrap_or_else(|| path.to_string_lossy());
    anyhow::anyhow!("{}: {name}", io_msg(&error))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mountinfo_lines() {
        let text = "22 1 0:21 / / rw,relatime shared:1 - btrfs /dev/nvme0n1p2 rw\n\
                    90 22 8:17 / /run/media/u/MY\\040STICK rw,nosuid shared:50 master:3 - vfat /dev/sdb1 rw\n\
                    91 22 0:50 / /mnt/box rw - fuse.sshfs host:/srv rw\n";
        let mounts = parse_mountinfo(text);
        assert_eq!(mounts.len(), 3);
        assert_eq!(mounts[1].point, PathBuf::from("/run/media/u/MY STICK"));
        assert_eq!(mounts[1].fstype, "vfat");
        assert_eq!(mounts[2].source, "host:/srv");
        assert_eq!(
            mount_point_of(Path::new("/run/media/u/MY STICK/a/b"), &mounts),
            PathBuf::from("/run/media/u/MY STICK")
        );
        assert_eq!(mount_point_of(Path::new("/home/u"), &mounts), PathBuf::from("/"));
    }

    #[test]
    fn readable_errors() {
        let error = io::Error::from_raw_os_error(libc::ENOENT);
        assert_eq!(io_msg(&error), "No such file or directory");
    }
}

mod mounts;
pub use mounts::*;
