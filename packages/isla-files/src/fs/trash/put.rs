//! Putting files in the trash: picking the home or topdir trash, reserving
//! a free name with its info file, then moving the file into `files/`.

use std::fs::{File, OpenOptions};
use std::io::{ErrorKind, Write};
use std::os::unix::fs::{MetadataExt, OpenOptionsExt};
use std::path::{Path, PathBuf};

use anyhow::{Context, Result, anyhow, bail};

use super::dirs::{home_trash, make_private_dir, topdir_trash};
use super::info::info_text;
use crate::fs::{names, sys};

/// `path` with its parent resolved (the item itself is not followed, so a
/// symlink is trashed as a link).
fn real_path(path: &Path) -> Result<PathBuf> {
    let name = path.file_name().ok_or_else(|| anyhow!("cannot trash {}", path.display()))?;
    let parent = path.parent().unwrap_or(Path::new("/"));
    let parent = std::fs::canonicalize(parent).map_err(|e| sys::io_err(e, path))?;
    Ok(parent.join(name))
}

/// Moves `path` to the right trash; returns where it went inside `files/`.
pub fn trash(path: &Path) -> Result<PathBuf> {
    let path = real_path(path)?;
    let meta = std::fs::symlink_metadata(&path).map_err(|e| sys::io_err(e, &path))?;
    let home = home_trash();
    make_private_dir(&home).with_context(|| format!("cannot create {}", home.display()))?;
    let home_dev = std::fs::metadata(&home)?.dev();
    if meta.dev() == home_dev {
        match trash_into(&path, &home, None) {
            // Same device but another mount (a bind mount): its topdir.
            Err(e)
                if e.downcast_ref::<std::io::Error>()
                    .is_some_and(|e| e.raw_os_error() == Some(libc::EXDEV)) => {}
            other => return other,
        }
    }
    let topdir = sys::mount_point_of(&path, &sys::mounts());
    let trash = topdir_trash(&topdir, sys::uid(), true)
        .ok_or_else(|| anyhow!("This drive has no trash: {}", topdir.display()))?;
    trash_into(&path, &trash, Some(&topdir))
}

/// Moves `path` (absolute, parent resolved) into `trash`. `topdir` is set
/// for a topdir trash, whose `Path=` is relative to it. The info file is
/// made first with O_EXCL, which reserves the name against other trashers.
pub(super) fn trash_into(path: &Path, trash: &Path, topdir: Option<&Path>) -> Result<PathBuf> {
    let files = trash.join("files");
    let info = trash.join("info");
    make_private_dir(&files)?;
    make_private_dir(&info)?;
    let name = path.file_name().and_then(|n| n.to_str()).ok_or_else(|| anyhow!("name is not UTF-8"))?;
    let is_dir = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?.is_dir();
    let original = original_path(path, topdir)?;
    let date = chrono::Local::now().format("%Y-%m-%dT%H:%M:%S").to_string();
    let text = info_text(original, &date);
    for step in 0..10_000 {
        let candidate = if step == 0 { name.to_owned() } else { names::keep_both_name(name, is_dir, step) };
        let target = files.join(&candidate);
        if std::fs::symlink_metadata(&target).is_ok() {
            continue;
        }
        let info_path = info.join(format!("{candidate}.trashinfo"));
        let Some(file) = reserve(&info_path)? else { continue };
        move_in(file, &text, &info_path, path, &target)?;
        return Ok(target);
    }
    bail!("no free name in the trash for {name}")
}

/// The `Path=` value: `path` itself, or relative to `topdir` when set.
fn original_path<'a>(path: &'a Path, topdir: Option<&Path>) -> Result<&'a str> {
    let original = match topdir {
        Some(top) => path
            .strip_prefix(top)
            .map_err(|_| anyhow!("{} is not under {}", path.display(), top.display()))?,
        None => path,
    };
    original.to_str().ok_or_else(|| anyhow!("path is not UTF-8"))
}

/// Creates `info_path` exclusively; `None` when another trasher has it.
fn reserve(info_path: &Path) -> Result<Option<File>> {
    match OpenOptions::new().write(true).create_new(true).mode(0o600).open(info_path) {
        Ok(file) => Ok(Some(file)),
        Err(e) if e.kind() == ErrorKind::AlreadyExists => Ok(None),
        Err(e) => Err(e.into()),
    }
}

/// Writes `text` to the reserved info file and renames `path` to `target`;
/// on failure the info file is removed again.
fn move_in(mut file: File, text: &str, info_path: &Path, path: &Path, target: &Path) -> Result<()> {
    let moved = file
        .write_all(text.as_bytes())
        .and_then(|_| file.sync_all())
        .and_then(|_| std::fs::rename(path, target));
    if let Err(e) = moved {
        let _ = std::fs::remove_file(info_path);
        return Err(e.into());
    }
    Ok(())
}
