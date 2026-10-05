//! Browsing: `list`, `stat`, `du`, `complete`.

use std::ffi::CString;
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow};
use serde_json::{Value, json};

use super::{recents, sys, trash};
use crate::entry::{entry, home};

/// The `list` reply for a directory, `recent:` or `trash:`.
pub fn list(path: &str, hidden: bool) -> Result<Value> {
    let keep = |e: &Value| hidden || !e["hidden"].as_bool().unwrap_or(false);
    match path {
        "recent:" => {
            let entries: Vec<Value> = recents::recents(500).into_iter().filter(keep).collect();
            Ok(json!({ "path": path, "entries": entries, "free": 0, "total": 0, "writable": false }))
        }
        "trash:" => {
            let entries: Vec<Value> = trash::list().into_iter().filter(keep).collect();
            let (free, total) = sys::space(&trash::home_trash());
            Ok(json!({ "path": path, "entries": entries, "free": free, "total": total, "writable": false }))
        }
        _ => list_dir(Path::new(path), hidden),
    }
}

fn list_dir(dir: &Path, hidden: bool) -> Result<Value> {
    if !dir.is_absolute() {
        return Err(anyhow!("not an absolute path: {}", dir.display()));
    }
    let read = std::fs::read_dir(dir).map_err(|e| sys::io_err(e, dir))?;
    let mut entries = Vec::new();
    for item in read.flatten() {
        let name = item.file_name();
        // Non UTF-8 names cannot cross the JSON wire.
        let Some(name) = name.to_str() else { continue };
        if !hidden && name.starts_with('.') {
            continue;
        }
        if let Some(e) = entry(&dir.join(name), true) {
            entries.push(e);
        }
    }
    let (free, total) = sys::space(dir);
    Ok(json!({
        "path": dir.to_string_lossy(),
        "entries": entries,
        "free": free,
        "total": total,
        "writable": sys::writable(dir),
    }))
}

/// `ls -l` style permission bits.
pub fn mode_string(mode: u32) -> String {
    let bit = |mask: u32, c: char| if mode & mask != 0 { c } else { '-' };
    let exec = |x: u32, special: u32, set: char, unset: char| match (mode & x != 0, mode & special != 0) {
        (true, true) => set,
        (false, true) => unset,
        (true, false) => 'x',
        (false, false) => '-',
    };
    [
        bit(0o400, 'r'),
        bit(0o200, 'w'),
        exec(0o100, 0o4000, 's', 'S'),
        bit(0o040, 'r'),
        bit(0o020, 'w'),
        exec(0o010, 0o2000, 's', 'S'),
        bit(0o004, 'r'),
        bit(0o002, 'w'),
        exec(0o001, 0o1000, 't', 'T'),
    ]
    .iter()
    .collect()
}

fn user_name(uid: u32) -> String {
    let mut buf = vec![0 as libc::c_char; 4096];
    let mut pwd: libc::passwd = unsafe { std::mem::zeroed() };
    let mut out: *mut libc::passwd = std::ptr::null_mut();
    // SAFETY: all pointers are live for the call; buf holds the strings.
    let rc = unsafe { libc::getpwuid_r(uid, &mut pwd, buf.as_mut_ptr(), buf.len(), &mut out) };
    if rc != 0 || out.is_null() {
        return uid.to_string();
    }
    // SAFETY: on success pw_name points into buf, NUL terminated.
    unsafe { std::ffi::CStr::from_ptr(pwd.pw_name) }.to_string_lossy().into_owned()
}

fn group_name(gid: u32) -> String {
    let mut buf = vec![0 as libc::c_char; 4096];
    let mut grp: libc::group = unsafe { std::mem::zeroed() };
    let mut out: *mut libc::group = std::ptr::null_mut();
    // SAFETY: all pointers are live for the call; buf holds the strings.
    let rc = unsafe { libc::getgrgid_r(gid, &mut grp, buf.as_mut_ptr(), buf.len(), &mut out) };
    if rc != 0 || out.is_null() {
        return gid.to_string();
    }
    // SAFETY: on success gr_name points into buf, NUL terminated.
    unsafe { std::ffi::CStr::from_ptr(grp.gr_name) }.to_string_lossy().into_owned()
}

/// Birth time from statx, 0 when the file system does not keep it.
fn birth_time(path: &Path) -> i64 {
    let Ok(c) = CString::new(path.as_os_str().as_bytes()) else { return 0 };
    let mut stx: libc::statx = unsafe { std::mem::zeroed() };
    // SAFETY: valid C string and a writable statx buffer.
    let rc = unsafe { libc::statx(libc::AT_FDCWD, c.as_ptr(), 0, libc::STATX_BTIME, &mut stx) };
    if rc == 0 && stx.stx_mask & libc::STATX_BTIME != 0 { stx.stx_btime.tv_sec } else { 0 }
}

/// The `stat` reply: Entry plus ownership, mode and all timestamps.
pub fn stat(path: &Path) -> Result<Value> {
    let link_meta = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
    let meta = std::fs::metadata(path).unwrap_or_else(|_| link_meta.clone());
    let mut value =
        entry(path, true).ok_or_else(|| anyhow!("{} has a name that is not UTF-8", path.display()))?;
    let target = if link_meta.file_type().is_symlink() {
        std::fs::read_link(path).map(|t| t.to_string_lossy().into_owned()).unwrap_or_default()
    } else {
        String::new()
    };
    let map = value.as_object_mut().expect("entries are objects");
    map.insert("mode".into(), mode_string(meta.mode()).into());
    map.insert("owner".into(), user_name(meta.uid()).into());
    map.insert("group".into(), group_name(meta.gid()).into());
    map.insert("atime".into(), meta.atime().into());
    map.insert("ctime".into(), meta.ctime().into());
    map.insert("btime".into(), birth_time(path).into());
    map.insert("target".into(), target.into());
    Ok(value)
}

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

fn walk(dir: &Path, totals: &mut (u64, u64, u64)) {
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

/// Path completion for what the user typed: folders first, then files,
/// whose names start with the last component (any case).
pub fn complete(prefix: &str) -> Result<Value> {
    // Plain string work: Path would drop a trailing "." the user typed.
    let home = home().to_string_lossy().into_owned();
    let expanded = if prefix == "~" {
        // "~" completes inside home, like "~/".
        format!("{home}/")
    } else if let Some(rest) = prefix.strip_prefix("~/") {
        format!("{home}/{rest}")
    } else if prefix.starts_with('/') {
        prefix.to_owned()
    } else {
        format!("{home}/{prefix}")
    };
    let cut = expanded.rfind('/').unwrap_or(0);
    let dir = PathBuf::from(if cut == 0 { "/" } else { &expanded[..cut] });
    let partial = expanded[cut + 1..].to_owned();
    let partial_lower = partial.to_lowercase();
    let mut dirs = Vec::new();
    let mut files = Vec::new();
    if let Ok(read) = std::fs::read_dir(&dir) {
        for item in read.flatten() {
            let Some(name) = item.file_name().to_str().map(str::to_owned) else { continue };
            if name.starts_with('.') && !partial.starts_with('.') {
                continue;
            }
            if !name.to_lowercase().starts_with(&partial_lower) {
                continue;
            }
            let path = dir.join(&name);
            let is_dir = path.is_dir();
            if is_dir { dirs.push((name, path)) } else { files.push((name, path)) }
        }
    }
    dirs.sort_by_key(|(name, _)| name.to_lowercase());
    files.sort_by_key(|(name, _)| name.to_lowercase());
    let matches: Vec<Value> =
        dirs.into_iter().chain(files).take(50).filter_map(|(_, path)| entry(&path, false)).collect();
    Ok(json!({ "dir": dir.to_string_lossy(), "matches": matches }))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn modes() {
        assert_eq!(mode_string(0o755), "rwxr-xr-x");
        assert_eq!(mode_string(0o644), "rw-r--r--");
        assert_eq!(mode_string(0o4755), "rwsr-xr-x");
        assert_eq!(mode_string(0o1777), "rwxrwxrwt");
        assert_eq!(mode_string(0o2640), "rw-r-S---");
    }

    #[test]
    fn listing_and_completion() {
        let dir = tempfile::tempdir().unwrap();
        let d = dir.path();
        std::fs::create_dir(d.join("Docs")).unwrap();
        std::fs::create_dir(d.join("downloads")).unwrap();
        std::fs::write(d.join("dog.txt"), "woof").unwrap();
        std::fs::write(d.join(".dotfile"), "").unwrap();
        std::fs::write(d.join("other"), "").unwrap();

        let listed = list(d.to_str().unwrap(), false).unwrap();
        assert_eq!(listed["entries"].as_array().unwrap().len(), 4);
        assert_eq!(listed["writable"], true);
        let listed = list(d.to_str().unwrap(), true).unwrap();
        assert_eq!(listed["entries"].as_array().unwrap().len(), 5);
        assert!(
            list(d.join("nope").to_str().unwrap(), false).unwrap_err().to_string().contains("No such file")
        );

        let done = complete(&format!("{}/do", d.display())).unwrap();
        let names: Vec<&str> =
            done["matches"].as_array().unwrap().iter().map(|m| m["name"].as_str().unwrap()).collect();
        assert_eq!(names, vec!["Docs", "downloads", "dog.txt"]);
        assert_eq!(done["dir"], d.to_str().unwrap());
        let done = complete(&format!("{}/.", d.display())).unwrap();
        assert_eq!(done["matches"][0]["name"], ".dotfile");

        let usage = du(d).unwrap();
        assert_eq!(usage["files"], 3);
        assert_eq!(usage["dirs"], 2);
        assert_eq!(usage["size"], 4);

        let info = stat(&d.join("dog.txt")).unwrap();
        assert_eq!(info["mode"].as_str().unwrap().len(), 9);
        assert!(!info["owner"].as_str().unwrap().is_empty());
        assert_eq!(info["target"], "");
    }
}
