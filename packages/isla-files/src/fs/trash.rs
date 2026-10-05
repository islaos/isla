//! The freedesktop Trash specification 1.0: the home trash for files on its
//! own file system, `$topdir/.Trash/$uid` or `$topdir/.Trash-$uid` on
//! other mounts. Listing (`trash:`), restore targets, delete forever.

use std::fs::{DirBuilder, OpenOptions};
use std::io::{ErrorKind, Write};
use std::os::unix::fs::{DirBuilderExt, MetadataExt, OpenOptionsExt};
use std::path::{Path, PathBuf};

use anyhow::{Context, Result, anyhow, bail};
use percent_encoding::{AsciiSet, NON_ALPHANUMERIC, percent_decode_str, utf8_percent_encode};
use serde_json::Value;

use super::{names, sys};

/// What `Path=` escapes: everything but unreserved characters and `/`,
/// as GLib writes it.
const PATH_SET: &AsciiSet =
    &NON_ALPHANUMERIC.remove(b'-').remove(b'.').remove(b'_').remove(b'~').remove(b'/');

pub fn home_trash() -> PathBuf {
    sys::data_home().join("Trash")
}

fn make_private_dir(path: &Path) -> std::io::Result<()> {
    match DirBuilder::new().recursive(true).mode(0o700).create(path) {
        Err(e) if e.kind() == ErrorKind::AlreadyExists => Ok(()),
        other => other,
    }
}

/// The trash of `topdir` for user `uid`: the shared `.Trash/$uid` when the
/// administrator made `.Trash` (a sticky directory, not a symlink), else
/// the per-user `.Trash-$uid`. With `create` the user directory is made
/// (0700) when missing; without it, `None` unless it already exists.
pub fn topdir_trash(topdir: &Path, uid: u32, create: bool) -> Option<PathBuf> {
    let admin = topdir.join(".Trash");
    if let Ok(meta) = std::fs::symlink_metadata(&admin) {
        let sticky = meta.mode() & libc::S_ISVTX != 0;
        if meta.is_dir() && sticky {
            let user = admin.join(uid.to_string());
            if create {
                let _ = make_private_dir(&user);
            }
            if std::fs::symlink_metadata(&user).is_ok_and(|m| m.is_dir()) {
                return Some(user);
            }
        }
    }
    let own = topdir.join(format!(".Trash-{uid}"));
    if create {
        let _ = make_private_dir(&own);
    }
    let meta = std::fs::symlink_metadata(&own).ok()?;
    // A planted symlink or someone else's directory is not our trash.
    (meta.is_dir() && meta.uid() == uid).then_some(own)
}

/// The topdir a trash directory belongs to, `None` for the home trash.
fn topdir_of(trash: &Path) -> Option<PathBuf> {
    let name = trash.file_name()?.to_str()?;
    if name.starts_with(".Trash-") {
        return trash.parent().map(Path::to_path_buf);
    }
    let parent = trash.parent()?;
    (parent.file_name()? == ".Trash").then(|| parent.parent().map(Path::to_path_buf)).flatten()
}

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

/// The `.trashinfo` body for `original` (already relative to the topdir
/// for topdir trashes) deleted at `date` (local `YYYY-MM-DDThh:mm:ss`).
pub fn info_text(original: &str, date: &str) -> String {
    let encoded = utf8_percent_encode(original, PATH_SET);
    format!("[Trash Info]\nPath={encoded}\nDeletionDate={date}\n")
}

/// Moves `path` (absolute, parent resolved) into `trash`. `topdir` is set
/// for a topdir trash, whose `Path=` is relative to it. The info file is
/// made first with O_EXCL, which reserves the name against other trashers.
pub fn trash_into(path: &Path, trash: &Path, topdir: Option<&Path>) -> Result<PathBuf> {
    let files = trash.join("files");
    let info = trash.join("info");
    make_private_dir(&files)?;
    make_private_dir(&info)?;
    let name = path.file_name().and_then(|n| n.to_str()).ok_or_else(|| anyhow!("name is not UTF-8"))?;
    let is_dir = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?.is_dir();
    let original = match topdir {
        Some(top) => path
            .strip_prefix(top)
            .map_err(|_| anyhow!("{} is not under {}", path.display(), top.display()))?,
        None => path,
    };
    let original = original.to_str().ok_or_else(|| anyhow!("path is not UTF-8"))?;
    let date = chrono::Local::now().format("%Y-%m-%dT%H:%M:%S").to_string();
    let text = info_text(original, &date);
    for step in 0..10_000 {
        let candidate = if step == 0 { name.to_owned() } else { names::keep_both_name(name, is_dir, step) };
        let target = files.join(&candidate);
        if std::fs::symlink_metadata(&target).is_ok() {
            continue;
        }
        let info_path = info.join(format!("{candidate}.trashinfo"));
        let mut file = match OpenOptions::new().write(true).create_new(true).mode(0o600).open(&info_path) {
            Ok(file) => file,
            Err(e) if e.kind() == ErrorKind::AlreadyExists => continue,
            Err(e) => return Err(e.into()),
        };
        if let Err(e) = file.write_all(text.as_bytes()).and_then(|_| file.sync_all()) {
            let _ = std::fs::remove_file(&info_path);
            return Err(e.into());
        }
        if let Err(e) = std::fs::rename(path, &target) {
            let _ = std::fs::remove_file(&info_path);
            return Err(e.into());
        }
        return Ok(target);
    }
    bail!("no free name in the trash for {name}")
}

/// `Path=` (decoded) and `DeletionDate=` as Unix seconds (0 if missing).
pub fn parse_info(text: &str) -> Option<(String, i64)> {
    let mut in_group = false;
    let mut path = None;
    let mut deleted = 0;
    for line in text.lines() {
        let line = line.trim();
        if line.starts_with('[') {
            in_group = line == "[Trash Info]";
            continue;
        }
        if !in_group {
            continue;
        }
        if let Some(value) = line.strip_prefix("Path=") {
            path = Some(percent_decode_str(value).decode_utf8().ok()?.into_owned());
        } else if let Some(value) = line.strip_prefix("DeletionDate=") {
            deleted = parse_date(value).unwrap_or(0);
        }
    }
    path.map(|p| (p, deleted))
}

fn parse_date(value: &str) -> Option<i64> {
    use chrono::TimeZone;
    let naive = chrono::NaiveDateTime::parse_from_str(value.trim(), "%Y-%m-%dT%H:%M:%S").ok()?;
    chrono::Local.from_local_datetime(&naive).earliest().map(|t| t.timestamp())
}

/// The trash directory holding `item` (`<trash>/files/<name>`), if `item`
/// is directly inside a trash.
pub fn trash_of(item: &Path) -> Option<PathBuf> {
    let files = item.parent()?;
    if files.file_name()? != "files" {
        return None;
    }
    let trash = files.parent()?;
    (trash == home_trash() || topdir_of(trash).is_some()).then(|| trash.to_path_buf())
}

fn info_path(trash: &Path, item: &Path) -> Option<PathBuf> {
    let name = item.file_name()?.to_str()?;
    Some(trash.join("info").join(format!("{name}.trashinfo")))
}

/// Where `item` came from and when it was deleted.
pub fn origin(item: &Path) -> Result<(PathBuf, i64)> {
    let trash = trash_of(item).ok_or_else(|| anyhow!("{} is not in the trash", item.display()))?;
    let info = info_path(&trash, item).ok_or_else(|| anyhow!("bad trash item"))?;
    let text = std::fs::read_to_string(&info).map_err(|e| sys::io_err(e, &info))?;
    let (path, deleted) = parse_info(&text).ok_or_else(|| anyhow!("{} has no Path", info.display()))?;
    let path = PathBuf::from(path);
    if path.is_absolute() {
        return Ok((path, deleted));
    }
    // Relative paths hang off the topdir (or, oddly, the home trash's dir).
    let base = topdir_of(&trash).or_else(|| trash.parent().map(Path::to_path_buf)).unwrap_or_default();
    Ok((base.join(path), deleted))
}

/// Drops the info file of `item` after it left the trash.
pub fn forget(item: &Path) {
    if let Some(info) = trash_of(item).and_then(|trash| info_path(&trash, item)) {
        let _ = std::fs::remove_file(info);
    }
}

/// Where restoring `item` puts it: its origin, or a keep-both name next to
/// it when that is taken.
pub fn restore_target(item: &Path) -> Result<PathBuf> {
    let (origin, _) = origin(item)?;
    let parent = origin.parent().ok_or_else(|| anyhow!("bad origin {}", origin.display()))?;
    if std::fs::symlink_metadata(&origin).is_err() {
        return Ok(origin);
    }
    let name = origin.file_name().and_then(|n| n.to_str()).ok_or_else(|| anyhow!("bad origin"))?;
    let is_dir = std::fs::symlink_metadata(item).is_ok_and(|m| m.is_dir());
    Ok(names::keep_both(parent, name, is_dir))
}

/// Every trash directory that exists: home first, then mounted topdirs.
pub fn trash_dirs() -> Vec<PathBuf> {
    let mut dirs = Vec::new();
    let home = home_trash();
    if home.is_dir() {
        dirs.push(home);
    }
    let uid = sys::uid();
    for mount in sys::mounts() {
        if sys::pseudo_fs(&mount.fstype) || !wanted_topdir(&mount.point) {
            continue;
        }
        if let Some(trash) = topdir_trash(&mount.point, uid, false)
            && !dirs.contains(&trash)
        {
            dirs.push(trash);
        }
    }
    dirs
}

/// Mount points that can hold a user's topdir trash; system trees are
/// skipped so a listing never stats them.
fn wanted_topdir(point: &Path) -> bool {
    const SKIP: &[&str] = &["/proc", "/sys", "/dev", "/nix/store", "/boot", "/efi"];
    !SKIP.iter().any(|skip| point.starts_with(skip))
        && !(point.starts_with("/run") && !point.starts_with("/run/media"))
}

/// Every item directly in a trash `files/` directory.
pub fn items() -> Vec<PathBuf> {
    let mut out = Vec::new();
    for trash in trash_dirs() {
        if let Ok(dir) = std::fs::read_dir(trash.join("files")) {
            out.extend(dir.flatten().map(|e| e.path()));
        }
    }
    out
}

pub fn count() -> usize {
    trash_dirs()
        .iter()
        .filter_map(|trash| std::fs::read_dir(trash.join("files")).ok())
        .map(|dir| dir.count())
        .sum()
}

/// The `trash:` listing: Entries named after the original file, with
/// `origin` and `deleted`.
pub fn list() -> Vec<Value> {
    items()
        .into_iter()
        .filter_map(|item| {
            let mut entry = crate::entry::entry(&item, true)?;
            let (origin, deleted) = origin(&item).unwrap_or_default();
            let map = entry.as_object_mut()?;
            if let Some(name) = origin.file_name().and_then(|n| n.to_str()) {
                map.insert("name".into(), name.into());
                map.insert("hidden".into(), name.starts_with('.').into());
            }
            map.insert("origin".into(), origin.to_string_lossy().into_owned().into());
            map.insert("deleted".into(), deleted.into());
            Some(entry)
        })
        .collect()
}

/// The `files/` directories to watch for `trash:` changes.
pub fn watch_dirs() -> Vec<PathBuf> {
    trash_dirs().into_iter().map(|t| t.join("files")).collect()
}

/// Info files and size caches of every trash, removed by emptying it.
pub fn leftovers() -> Vec<PathBuf> {
    let mut out = Vec::new();
    for trash in trash_dirs() {
        if let Ok(dir) = std::fs::read_dir(trash.join("info")) {
            out.extend(dir.flatten().map(|e| e.path()));
        }
        out.push(trash.join("directorysizes"));
    }
    out
}

#[cfg(test)]
mod tests {
    use std::os::unix::fs::PermissionsExt;

    use super::*;

    #[test]
    fn info_file_encoding() {
        let text = info_text("/home/u/a b%c#ç.txt", "2024-05-06T07:08:09");
        assert_eq!(
            text,
            "[Trash Info]\nPath=/home/u/a%20b%25c%23%C3%A7.txt\nDeletionDate=2024-05-06T07:08:09\n"
        );
        let (path, deleted) = parse_info(&text).unwrap();
        assert_eq!(path, "/home/u/a b%c#ç.txt");
        assert!(deleted > 0);
        assert_eq!(parse_info("[Other]\nPath=/x\n"), None);
    }

    #[test]
    fn trash_and_restore_round_trip() {
        let root = tempfile::tempdir().unwrap();
        let trash = root.path().join("Trash");
        let work = root.path().join("work");
        std::fs::create_dir(&work).unwrap();
        let file = work.join("a b.txt");
        std::fs::write(&file, "hello").unwrap();

        let item = trash_into(&file, &trash, None).unwrap();
        assert_eq!(item, trash.join("files/a b.txt"));
        assert!(!file.exists());
        let info = std::fs::read_to_string(trash.join("info/a b.txt.trashinfo")).unwrap();
        assert!(info.contains(&format!("Path={}/a%20b.txt\n", work.display())), "{info}");
        assert!(info.contains("DeletionDate="));

        // Same name trashed again gets a keep-both name in files/.
        std::fs::write(&file, "second").unwrap();
        let second = trash_into(&file, &trash, None).unwrap();
        assert_eq!(second, trash.join("files/a b (2).txt"));
        assert!(trash.join("info/a b (2).txt.trashinfo").exists());

        // trash_of only knows real trash layouts, so restore by hand here.
        let (origin, _) = {
            let text = std::fs::read_to_string(trash.join("info/a b.txt.trashinfo")).unwrap();
            let (p, d) = parse_info(&text).unwrap();
            (PathBuf::from(p), d)
        };
        assert_eq!(origin, file);
        std::fs::rename(&item, &origin).unwrap();
        assert_eq!(std::fs::read_to_string(&file).unwrap(), "hello");
    }

    #[test]
    fn topdir_trash_restores_relative() {
        let top = tempfile::tempdir().unwrap();
        let uid = sys::uid();
        let dir = top.path().join("docs");
        std::fs::create_dir(&dir).unwrap();
        let file = dir.join("x.tar.gz");
        std::fs::write(&file, "x").unwrap();
        let trash = topdir_trash(top.path(), uid, true).unwrap();
        assert_eq!(trash, top.path().join(format!(".Trash-{uid}")));
        let item = trash_into(&file, &trash, Some(top.path())).unwrap();
        let info = std::fs::read_to_string(trash.join("info/x.tar.gz.trashinfo")).unwrap();
        assert!(info.contains("Path=docs/x.tar.gz\n"), "{info}");
        assert_eq!(trash_of(&item), Some(trash.clone()));
        let (origin, deleted) = origin(&item).unwrap();
        assert_eq!(origin, file);
        assert!(deleted > 0);
        assert_eq!(restore_target(&item).unwrap(), file);
        std::fs::write(&file, "new").unwrap();
        assert_eq!(restore_target(&item).unwrap(), dir.join("x (2).tar.gz"));
        forget(&item);
        assert!(!trash.join("info/x.tar.gz.trashinfo").exists());
    }

    #[test]
    fn topdir_selection_rules() {
        let uid = sys::uid();
        // No .Trash: the per-user .Trash-$uid.
        let top = tempfile::tempdir().unwrap();
        assert_eq!(topdir_trash(top.path(), uid, false), None);
        assert_eq!(topdir_trash(top.path(), uid, true), Some(top.path().join(format!(".Trash-{uid}"))));

        // A sticky .Trash: the shared $topdir/.Trash/$uid.
        let top = tempfile::tempdir().unwrap();
        let admin = top.path().join(".Trash");
        std::fs::create_dir(&admin).unwrap();
        std::fs::set_permissions(&admin, std::fs::Permissions::from_mode(0o1777)).unwrap();
        let shared = topdir_trash(top.path(), uid, true).unwrap();
        assert_eq!(shared, admin.join(uid.to_string()));
        assert_eq!(topdir_of(&shared).as_deref(), Some(top.path()));

        // .Trash without the sticky bit is ignored.
        let top = tempfile::tempdir().unwrap();
        let admin = top.path().join(".Trash");
        std::fs::create_dir(&admin).unwrap();
        std::fs::set_permissions(&admin, std::fs::Permissions::from_mode(0o777)).unwrap();
        assert_eq!(topdir_trash(top.path(), uid, true), Some(top.path().join(format!(".Trash-{uid}"))));

        // A symlinked .Trash is ignored too, even when it points at a sticky dir.
        let top = tempfile::tempdir().unwrap();
        let real = top.path().join("real");
        std::fs::create_dir(&real).unwrap();
        std::fs::set_permissions(&real, std::fs::Permissions::from_mode(0o1777)).unwrap();
        std::os::unix::fs::symlink(&real, top.path().join(".Trash")).unwrap();
        assert_eq!(topdir_trash(top.path(), uid, true), Some(top.path().join(format!(".Trash-{uid}"))));
        assert!(!real.join(uid.to_string()).exists());
    }
}
