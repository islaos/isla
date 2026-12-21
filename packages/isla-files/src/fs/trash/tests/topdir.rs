// Tests of topdir trashes.

use super::*;

#[test]
fn topdir_restore_stays_under_topdir() {
    let top = tempfile::tempdir().unwrap();
    let trash = topdir_trash(top.path(), sys::uid(), true).unwrap();
    let inside = top.path().join("docs/x.png");
    assert_eq!(checked_origin(Path::new("./docs/x.png"), &trash).unwrap(), inside);
    assert_eq!(checked_origin(&inside, &trash).unwrap(), inside);
    assert!(checked_origin(Path::new("/etc/passwd"), &trash).is_err());
    assert!(checked_origin(Path::new("."), &trash).is_err());
    assert!(checked_origin(top.path(), &trash).is_err());
}

#[test]
fn topdir_restore_refuses_a_planted_link() {
    // A folder in the drive replaced by a link out of it: the restore
    // under it fails instead of following the link.
    let top = tempfile::tempdir().unwrap();
    let away = tempfile::tempdir().unwrap();
    let trash = topdir_trash(top.path(), sys::uid(), true).unwrap();
    std::os::unix::fs::symlink(away.path(), top.path().join("docs")).unwrap();
    assert!(checked_origin(Path::new("docs/x.png"), &trash).is_err());
    assert!(checked_origin(Path::new("docs/deeper/x.png"), &trash).is_err());

    // A real folder, and one not made yet, still restore.
    std::fs::create_dir(top.path().join("real")).unwrap();
    assert!(checked_origin(Path::new("real/x.png"), &trash).is_ok());
    assert!(checked_origin(Path::new("new/sub/x.png"), &trash).is_ok());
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

/// A drive with `real/x.png` trashed, and the trash item.
pub(super) fn trashed_below_real() -> (tempfile::TempDir, PathBuf, PathBuf) {
    let top = tempfile::tempdir().unwrap();
    std::fs::create_dir(top.path().join("real")).unwrap();
    let file = top.path().join("real/x.png");
    std::fs::write(&file, "x").unwrap();
    let trash = topdir_trash(top.path(), sys::uid(), true).unwrap();
    let item = trash_into(&file, &trash, Some(top.path())).unwrap();
    (top, trash, item)
}

#[test]
fn restore_beneath_makes_folders_and_keeps_both() {
    let (top, trash, item) = trashed_below_real();
    // The info file now names a folder that does not exist yet.
    let info = trash.join("info/x.png.trashinfo");
    std::fs::write(&info, info_text("new/sub/x.png", "2024-05-06T07:08:09")).unwrap();
    let restored = restore_beneath(&item).unwrap().unwrap();
    assert_eq!(restored, top.path().join("new/sub/x.png"));
    assert_eq!(std::fs::read_to_string(&restored).unwrap(), "x");
    assert!(!item.exists());

    // A taken name restores next to it, never over it.
    let (top, trash, item) = trashed_below_real();
    std::fs::write(top.path().join("real/x.png"), "mine").unwrap();
    let restored = restore_beneath(&item).unwrap().unwrap();
    assert_eq!(restored, top.path().join("real/x (2).png"));
    assert_eq!(std::fs::read_to_string(top.path().join("real/x.png")).unwrap(), "mine");
    drop(trash);
}

#[test]
fn restore_beneath_does_not_follow_a_link_planted_below_the_first_level() {
    let (top, trash, item) = trashed_below_real();
    let away = tempfile::tempdir().unwrap();
    // The folder check passes (top/real/link does not exist yet) ...
    let info = trash.join("info/x.png.trashinfo");
    std::fs::write(&info, info_text("real/link/x.png", "2024-05-06T07:08:09")).unwrap();
    assert_eq!(origin(&item).unwrap().0, top.path().join("real/link/x.png"));
    // ... and a link takes its place before the restore opens it.
    std::os::unix::fs::symlink(away.path(), top.path().join("real/link")).unwrap();
    assert!(restore_beneath(&item).is_err());
    assert!(item.exists());
    assert_eq!(std::fs::read_dir(away.path()).unwrap().count(), 0);

    // The walk itself refuses links at any depth, with no help from the
    // lexical check, and makes nothing through them.
    for rel in ["real/link", "real/link/deeper"] {
        assert!(open_dir_beneath(top.path(), Path::new(rel)).is_err(), "{rel}");
    }
    std::os::unix::fs::symlink(away.path(), top.path().join("first")).unwrap();
    assert!(open_dir_beneath(top.path(), Path::new("first")).is_err());
    assert_eq!(std::fs::read_dir(away.path()).unwrap().count(), 0);
}
