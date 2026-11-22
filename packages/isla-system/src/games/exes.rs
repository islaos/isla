//! A game folder's executables, the names its exceptions can use: Windows
//! `.exe` files (Wine) and native ELF executables to depth 2, without
//! installers, crash handlers and redistributables, symlinks never
//! followed; the likely game first.

use std::fs::{File, Metadata};
use std::io::Read;
use std::os::unix::fs::{OpenOptionsExt, PermissionsExt};
use std::path::Path;

use serde_json::{Value, json};

use super::settings::valid_exe;

const MAX_EXES: usize = 8;
const MAX_DEPTH: usize = 2;
/// Entries looked at per game, so a huge folder costs little.
const MAX_ENTRIES: usize = 4000;
const SKIPPED_DIRS: [&str; 2] = ["_commonredist", "redist"];

#[derive(Debug, PartialEq)]
pub struct Exe {
    /// The file's name, without `.exe` for a Wine one.
    pub exe: String,
    pub wine: bool,
    pub depth: usize,
    pub size: u64,
    /// At depth 0 beside a `<stem>_Data` folder (a Unity game).
    pub unity: bool,
}

impl Exe {
    pub fn to_json(&self) -> Value {
        json!({ "exe": self.exe, "wine": self.wine })
    }
}

/// An installer, a crash handler or a redistributable (any case).
pub fn helper(name: &str) -> bool {
    let name = name.to_ascii_lowercase();
    ["unitycrashhandler", "crashpad", "unins", "dxsetup", "vc_redist"].iter().any(|p| name.starts_with(p))
        || name.contains("redist")
        || name.contains("crashhandler")
        || name.contains("crashreport")
}

/// The file without its last extension (`Game.x86_64` -> `Game`).
fn stem(name: &str) -> &str {
    name.rfind('.').filter(|&dot| dot > 0).map_or(name, |dot| &name[..dot])
}

/// Whether a name may be an exe, before any stat or open (a game folder
/// holds thousands of data files, all executable on some mounts): Some
/// true for `*.exe`, Some false for a native-looking name (no extension,
/// or `.x86_64`, `.x86`, `.bin`, `.elf`), None otherwise or for a helper.
fn kind(name: &str) -> Option<bool> {
    let lower = name.to_ascii_lowercase();
    if helper(&lower) {
        return None;
    }
    if lower.ends_with(".exe") {
        return Some(true);
    }
    let native = [".x86_64", ".x86", ".bin", ".elf"].iter().any(|ext| lower.ends_with(ext));
    (native || stem(&lower) == lower).then_some(false)
}

/// An exec bit and ELF's magic (opened without following a link or
/// waiting on a FIFO).
fn elf(path: &Path, meta: &Metadata) -> bool {
    if meta.permissions().mode() & 0o111 == 0 {
        return false;
    }
    let mut options = std::fs::OpenOptions::new();
    options.read(true).custom_flags(libc::O_NOFOLLOW | libc::O_NONBLOCK);
    let mut magic = [0u8; 4];
    options.open(path).and_then(|file: File| file.take(4).read_exact(&mut magic)).is_ok()
        && magic == *b"\x7fELF"
}

/// The exe the regular file `name` in `dir` stands for, if any.
fn exe(dir: &Path, name: &str, wine: bool, depth: usize) -> Option<Exe> {
    let path = dir.join(name);
    let meta = std::fs::symlink_metadata(&path).ok().filter(Metadata::is_file)?;
    if !wine && !elf(&path, &meta) {
        return None;
    }
    let exe = if wine { name[..name.len() - 4].to_string() } else { name.to_string() };
    let unity = depth == 0 && dir.join(format!("{}_Data", stem(name))).is_dir();
    valid_exe(&exe, wine).then_some(Exe { exe, wine, depth, size: meta.len(), unity })
}

/// The exes under `root`, breadth first so the entry budget cuts the
/// deepest folders, never the top; each entry by its type from the
/// listing (a link is neither a file nor a folder, so never followed).
fn walk(root: &Path) -> Vec<Exe> {
    let mut out = Vec::new();
    let mut budget = MAX_ENTRIES;
    let mut queue = std::collections::VecDeque::from([(root.to_path_buf(), 0)]);
    while let Some((dir, depth)) = queue.pop_front() {
        let Ok(entries) = std::fs::read_dir(&dir) else { continue };
        for entry in entries.flatten() {
            if budget == 0 {
                return out;
            }
            budget -= 1;
            let (Ok(name), Ok(kind_of)) = (entry.file_name().into_string(), entry.file_type()) else {
                continue;
            };
            if kind_of.is_dir() {
                if depth < MAX_DEPTH && !SKIPPED_DIRS.contains(&name.to_ascii_lowercase().as_str()) {
                    queue.push_back((dir.join(&name), depth + 1));
                }
            } else if let Some(wine) = kind_of.is_file().then(|| kind(&name)).flatten() {
                out.extend(exe(&dir, &name, wine, depth));
            }
        }
    }
    out
}

/// At most 8: a Unity game's exe first, then depth 0, then by size
/// (largest first), then by name; one entry per (exe, wine).
pub fn find(dir: &Path) -> Vec<Exe> {
    let mut out = walk(dir);
    out.sort_by(|a, b| {
        (!a.unity, a.depth != 0, std::cmp::Reverse(a.size), &a.exe, a.depth).cmp(&(
            !b.unity,
            b.depth != 0,
            std::cmp::Reverse(b.size),
            &b.exe,
            b.depth,
        ))
    });
    let mut seen = Vec::new();
    out.retain(|e| {
        let key = (e.exe.clone(), e.wine);
        let new = !seen.contains(&key);
        seen.push(key);
        new
    });
    out.truncate(MAX_EXES);
    out
}
