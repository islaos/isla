//! Where trashes live: the home trash, topdir trashes on other mounts
//! (`.Trash/$uid` or `.Trash-$uid`), and which trash holds an item.

use std::fs::DirBuilder;
use std::io::ErrorKind;
use std::os::unix::fs::{DirBuilderExt, MetadataExt};
use std::path::{Path, PathBuf};

use crate::fs::sys;

pub fn home_trash() -> PathBuf {
    sys::data_home().join("Trash")
}

pub(super) fn make_private_dir(path: &Path) -> std::io::Result<()> {
    match DirBuilder::new().recursive(true).mode(0o700).create(path) {
        Err(e) if e.kind() == ErrorKind::AlreadyExists => Ok(()),
        other => other,
    }
}

/// The trash of `topdir` for user `uid`: the shared `.Trash/$uid` when the
/// administrator made `.Trash` (a sticky directory, not a symlink), else
/// the per-user `.Trash-$uid`. With `create` the user directory is made
/// (0700) when missing; without it, `None` unless it already exists.
pub(super) fn topdir_trash(topdir: &Path, uid: u32, create: bool) -> Option<PathBuf> {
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
pub(super) fn topdir_of(trash: &Path) -> Option<PathBuf> {
    let name = trash.file_name()?.to_str()?;
    if name.starts_with(".Trash-") {
        return trash.parent().map(Path::to_path_buf);
    }
    let parent = trash.parent()?;
    (parent.file_name()? == ".Trash").then(|| parent.parent().map(Path::to_path_buf)).flatten()
}

/// The trash directory holding `item` (`<trash>/files/<name>`), if `item`
/// is directly inside a trash.
pub(super) fn trash_of(item: &Path) -> Option<PathBuf> {
    let files = item.parent()?;
    if files.file_name()? != "files" {
        return None;
    }
    let trash = files.parent()?;
    (trash == home_trash() || topdir_of(trash).is_some()).then(|| trash.to_path_buf())
}

/// Every trash directory that exists: home first, then mounted topdirs.
pub(super) fn trash_dirs() -> Vec<PathBuf> {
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
