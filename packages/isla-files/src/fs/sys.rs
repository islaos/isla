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
    let Ok(c) = cpath(path) else { return (0, 0) };
    let mut st: libc::statvfs = unsafe { std::mem::zeroed() };
    // SAFETY: `c` is a valid C string and `st` a writable statvfs.
    if unsafe { libc::statvfs(c.as_ptr(), &mut st) } != 0 {
        return (0, 0);
    }
    let unit = st.f_frsize as u64;
    (st.f_bavail as u64 * unit, st.f_blocks as u64 * unit)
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

/// One line of /proc/self/mountinfo.
#[derive(Debug, Clone, PartialEq)]
pub struct Mount {
    pub point: PathBuf,
    pub fstype: String,
    pub source: String,
}

/// Unescapes mountinfo's octal escapes (`\040` is a space).
fn unescape(field: &str) -> String {
    let bytes = field.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut i = 0;
    while i < bytes.len() {
        let octal = bytes.get(i + 1..i + 4).is_some_and(|d| d.iter().all(|b| (b'0'..=b'7').contains(b)));
        if bytes[i] == b'\\' && octal {
            let value = (bytes[i + 1] - b'0') as u32 * 64
                + (bytes[i + 2] - b'0') as u32 * 8
                + (bytes[i + 3] - b'0') as u32;
            out.push(value as u8);
            i += 4;
        } else {
            out.push(bytes[i]);
            i += 1;
        }
    }
    String::from_utf8_lossy(&out).into_owned()
}

pub fn parse_mountinfo(text: &str) -> Vec<Mount> {
    text.lines()
        .filter_map(|line| {
            let mut fields = line.split(' ');
            let point = fields.nth(4)?;
            // Optional fields run until the lone "-".
            let mut rest = fields.skip_while(|f| *f != "-");
            rest.next()?;
            let fstype = rest.next()?;
            let source = rest.next().unwrap_or("");
            Some(Mount {
                point: PathBuf::from(unescape(point)),
                fstype: unescape(fstype),
                source: unescape(source),
            })
        })
        .collect()
}

pub fn mounts() -> Vec<Mount> {
    std::fs::read_to_string("/proc/self/mountinfo").map(|t| parse_mountinfo(&t)).unwrap_or_default()
}

/// Kernel and virtual file systems that never hold user files (and where a
/// stat could trigger an automount).
pub fn pseudo_fs(fstype: &str) -> bool {
    matches!(
        fstype,
        "proc"
            | "sysfs"
            | "devtmpfs"
            | "devpts"
            | "cgroup"
            | "cgroup2"
            | "securityfs"
            | "debugfs"
            | "tracefs"
            | "pstore"
            | "bpf"
            | "configfs"
            | "fusectl"
            | "hugetlbfs"
            | "mqueue"
            | "autofs"
            | "efivarfs"
            | "binfmt_misc"
            | "nsfs"
            | "ramfs"
            | "rpc_pipefs"
            | "overlay"
            | "squashfs"
            | "fuse.portal"
            | "fuse.gvfsd-fuse"
    )
}

/// The mount point holding `path` (longest matching prefix; `path` should
/// be absolute and free of symlinks).
pub fn mount_point_of(path: &Path, mounts: &[Mount]) -> PathBuf {
    mounts
        .iter()
        .map(|m| &m.point)
        .filter(|point| path.starts_with(point))
        .max_by_key(|point| point.as_os_str().len())
        .cloned()
        .unwrap_or_else(|| PathBuf::from("/"))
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
