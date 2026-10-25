//! The ELF interpreter a tool names (`PT_INTERP`), which the kernel opens for exec too.

use std::ffi::OsStr;
use std::fs::File;
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::FileExt;
use std::path::{Path, PathBuf};

const PT_INTERP: u32 = 3;
/// A program header's size in a 64-bit ELF.
const PH_SIZE: u64 = 56;
/// More program headers than any real binary has.
const MAX_HEADERS: u64 = 128;
const MAX_PATH: u64 = 4096;

fn u16_at(bytes: &[u8], at: usize) -> u64 {
    u64::from(u16::from_le_bytes([bytes[at], bytes[at + 1]]))
}

fn u32_at(bytes: &[u8], at: usize) -> u32 {
    let mut word = [0; 4];
    word.copy_from_slice(&bytes[at..at + 4]);
    u32::from_le_bytes(word)
}

fn u64_at(bytes: &[u8], at: usize) -> u64 {
    let mut word = [0; 8];
    word.copy_from_slice(&bytes[at..at + 8]);
    u64::from_le_bytes(word)
}

/// The interpreter `path` (a 64-bit little-endian ELF) asks for, or `None`
/// for a static binary or anything that is not such an ELF.
pub(super) fn interpreter(path: &Path) -> Option<PathBuf> {
    let file = File::open(path).ok()?;
    let mut header = [0u8; 64];
    file.read_exact_at(&mut header, 0).ok()?;
    if &header[..4] != b"\x7fELF" || header[4] != 2 || header[5] != 1 || u16_at(&header, 54) < PH_SIZE {
        return None;
    }
    let (table, entry) = (u64_at(&header, 32), u16_at(&header, 54));
    (0..u16_at(&header, 56).min(MAX_HEADERS)).find_map(|n| {
        let mut ph = [0u8; PH_SIZE as usize];
        file.read_exact_at(&mut ph, table.checked_add(n * entry)?).ok()?;
        (u32_at(&ph, 0) == PT_INTERP).then(|| read_path(&file, u64_at(&ph, 8), u64_at(&ph, 32)))?
    })
}

/// The NUL-terminated path of `size` bytes at `offset`.
fn read_path(file: &File, offset: u64, size: u64) -> Option<PathBuf> {
    if size == 0 || size > MAX_PATH {
        return None;
    }
    let mut name = vec![0u8; size as usize];
    file.read_exact_at(&mut name, offset).ok()?;
    let end = name.iter().position(|&b| b == 0).unwrap_or(name.len());
    Some(PathBuf::from(OsStr::from_bytes(&name[..end])))
}
