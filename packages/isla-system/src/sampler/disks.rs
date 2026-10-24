//! Disks: the real mounts of `/proc/self/mountinfo` (filtered, one per
//! device), their use from `statvfs`, `/` first then the largest.

use std::ffi::{CStr, CString};
use std::time::{Duration, Instant};

use serde_json::{Value, json};

const TYPES: [&str; 11] =
    ["ext2", "ext3", "ext4", "btrfs", "xfs", "f2fs", "zfs", "bcachefs", "jfs", "ntfs3", "exfat"];
/// Boot partitions, and removable media (udisks mounts them under
/// `/run/media`): `statvfs` on a sleeping USB disk would wake it and stall
/// every sample behind it.
const HIDDEN: [&str; 4] = ["/boot", "/efi", "/run/media", "/media"];
const MOST: usize = 4;
/// The mount list is re-read at most this often.
const REREAD: Duration = Duration::from_secs(15);

/// A kept mount: its device (`major:minor`) and mount point.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Mount {
    pub device: String,
    pub path: String,
}

/// The real mounts, one per device (the shortest mount point wins, so a
/// bind mount of the root's device goes).
pub fn parse_mountinfo(text: &str) -> Vec<Mount> {
    let mut mounts: Vec<Mount> = Vec::new();
    for line in text.lines() {
        let Some((left, right)) = line.split_once(" - ") else { continue };
        let fields: Vec<&str> = left.split_ascii_whitespace().collect();
        let (Some(device), Some(path)) = (fields.get(2), fields.get(4)) else { continue };
        let fstype = right.split_ascii_whitespace().next().unwrap_or("");
        let path = unescape(path);
        if !TYPES.contains(&fstype) || HIDDEN.iter().any(|hidden| under(&path, hidden)) {
            continue;
        }
        match mounts.iter_mut().find(|mount| mount.device == *device) {
            Some(mount) if path.len() < mount.path.len() => mount.path = path,
            Some(_) => {}
            None => mounts.push(Mount { device: (*device).to_owned(), path }),
        }
    }
    mounts
}

fn under(path: &str, dir: &str) -> bool {
    path.strip_prefix(dir).is_some_and(|rest| rest.is_empty() || rest.starts_with('/'))
}

/// mountinfo writes space, tab, newline and backslash as `\ooo`.
pub fn unescape(field: &str) -> String {
    let bytes = field.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut i = 0;
    while i < bytes.len() {
        let octal = bytes
            .get(i + 1..i + 4)
            .filter(|d| bytes[i] == b'\\' && d.iter().all(|b| (b'0'..=b'7').contains(b)));
        match octal {
            Some(d) => {
                out.push((d[0] - b'0') * 64 + (d[1] - b'0') * 8 + (d[2] - b'0'));
                i += 4;
            }
            None => {
                out.push(bytes[i]);
                i += 1;
            }
        }
    }
    String::from_utf8_lossy(&out).into_owned()
}

/// One disk's use, in bytes.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Disk {
    pub mount: String,
    pub used: u64,
    pub total: u64,
}

/// `/` first, then by total size, largest first; at most four.
pub fn order(disks: &mut Vec<Disk>) {
    disks.sort_by(|a, b| (b.mount == "/").cmp(&(a.mount == "/")).then(b.total.cmp(&a.total)));
    disks.truncate(MOST);
}

#[derive(Default)]
pub struct Disks {
    mounts: Vec<(String, CString)>,
    read_at: Option<Instant>,
}

impl Disks {
    pub fn reset(&mut self) {
        self.read_at = None;
    }

    pub fn sample(&mut self, now: Instant) -> Value {
        if self.read_at.is_none_or(|at| now.saturating_duration_since(at) >= REREAD) {
            self.read_at = Some(now);
            let text = std::fs::read_to_string("/proc/self/mountinfo").unwrap_or_default();
            self.mounts = parse_mountinfo(&text)
                .into_iter()
                .filter_map(|mount| CString::new(mount.path.as_str()).ok().map(|c| (mount.path, c)))
                .collect();
        }
        let mut disks: Vec<Disk> = self
            .mounts
            .iter()
            .filter_map(|(mount, c)| {
                let (used, total) = statvfs(c)?;
                Some(Disk { mount: mount.clone(), used, total })
            })
            .collect();
        order(&mut disks);
        let list: Vec<Value> =
            disks.iter().map(|d| json!({ "mount": d.mount, "used": d.used, "total": d.total })).collect();
        Value::Array(list)
    }
}

/// (used, total) bytes.
fn statvfs(path: &CStr) -> Option<(u64, u64)> {
    let mut stat = std::mem::MaybeUninit::<libc::statvfs>::uninit();
    // SAFETY: a valid C string and a buffer statvfs fills when it returns 0.
    let stat = unsafe {
        if libc::statvfs(path.as_ptr(), stat.as_mut_ptr()) != 0 {
            return None;
        }
        stat.assume_init()
    };
    let size = stat.f_frsize;
    Some((stat.f_blocks.saturating_sub(stat.f_bfree) * size, stat.f_blocks * size))
}
