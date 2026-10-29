//! `attachment`'s file: saved under a name nothing else holds, readable
//! by the user alone, in the asked folder, else `ISLA_MAIL_DOWNLOADS`,
//! else XDG Downloads; and the opened attachments' cache cleaned.

use std::fs::{DirBuilder, OpenOptions};
use std::io::{ErrorKind, Write};
use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt};
use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::{Duration, SystemTime};

use anyhow::{Context, Result};

/// The folder `attachment` saves to when the request names none.
pub fn downloads() -> PathBuf {
    if let Some(dir) = std::env::var_os("ISLA_MAIL_DOWNLOADS").filter(|d| !d.is_empty()) {
        return PathBuf::from(dir);
    }
    let home = std::env::var_os("HOME").map(PathBuf::from).unwrap_or_else(std::env::temp_dir);
    let asked = Command::new("xdg-user-dir").arg("DOWNLOAD").output().ok();
    let dir = asked
        .filter(|o| o.status.success())
        .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_owned())
        .filter(|d| !d.is_empty() && Path::new(d) != home);
    dir.map_or_else(|| home.join("Downloads"), PathBuf::from)
}

/// Where the island saves attachments it opens (`$XDG_CACHE_HOME/isla/mail-attachments`).
fn opened_dir() -> Option<PathBuf> {
    let base = std::env::var_os("XDG_CACHE_HOME")
        .filter(|d| !d.is_empty())
        .map(PathBuf::from)
        .or_else(|| std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".cache")))?;
    Some(base.join("isla").join("mail-attachments"))
}

/// Deletes the opened attachments older than a day, at start: mail is
/// private and the cache is not meant to keep it.
pub fn clean_opened() {
    let Some(dir) = opened_dir() else { return };
    remove_older(&dir, SystemTime::now() - Duration::from_secs(24 * 3600));
}

fn remove_older(dir: &Path, before: SystemTime) {
    let Ok(entries) = std::fs::read_dir(dir) else { return };
    for entry in entries.flatten() {
        let Ok(meta) = entry.metadata() else { continue };
        if meta.is_dir() {
            remove_older(&entry.path(), before);
            let _ = std::fs::remove_dir(entry.path());
        } else if meta.modified().is_ok_and(|m| m < before) {
            let _ = std::fs::remove_file(entry.path());
        }
    }
}

/// A file name safe to create: no folders, no leading dot, no controls.
fn safe(name: &str) -> String {
    let base = name.rsplit(['/', '\\']).next().unwrap_or_default();
    let clean: String = base.chars().filter(|c| !c.is_control()).collect();
    let clean = clean.trim().trim_start_matches('.').to_owned();
    if clean.is_empty() { "attachment".into() } else { clean }
}

/// `name`, then `name (1)`, `name (2)`... before the extension.
fn candidate(name: &str, n: u32) -> String {
    if n == 0 {
        return name.to_owned();
    }
    match name.rsplit_once('.') {
        Some((stem, ext)) if !stem.is_empty() => format!("{stem} ({n}).{ext}"),
        _ => format!("{name} ({n})"),
    }
}

/// Writes `bytes` as `name` in `dir` (created if missing) without
/// replacing anything, and returns the path.
pub fn save(dir: &Path, name: &str, bytes: &[u8]) -> Result<PathBuf> {
    DirBuilder::new()
        .recursive(true)
        .mode(0o700)
        .create(dir)
        .with_context(|| format!("creating {}", dir.display()))?;
    let name = safe(name);
    for n in 0..1000 {
        let path = dir.join(candidate(&name, n));
        match OpenOptions::new().write(true).create_new(true).mode(0o600).open(&path) {
            Ok(mut file) => {
                file.write_all(bytes).with_context(|| format!("writing {}", path.display()))?;
                return Ok(path);
            }
            Err(error) if error.kind() == ErrorKind::AlreadyExists => continue,
            Err(error) => return Err(error).with_context(|| format!("creating {}", path.display())),
        }
    }
    anyhow::bail!("no free name for {name} in {}", dir.display())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names_are_unique_and_safe() {
        let dir = tempfile::tempdir().unwrap();
        let first = save(dir.path(), "../report.pdf", b"a").unwrap();
        let second = save(dir.path(), "report.pdf", b"b").unwrap();
        assert_eq!(first, dir.path().join("report.pdf"));
        assert_eq!(second, dir.path().join("report (1).pdf"));
        assert_eq!(save(dir.path(), ".bashrc", b"c").unwrap(), dir.path().join("bashrc"));
        assert_eq!(std::fs::read(&first).unwrap(), b"a");
        use std::os::unix::fs::PermissionsExt;
        assert_eq!(std::fs::metadata(&first).unwrap().permissions().mode() & 0o777, 0o600);
    }
}
