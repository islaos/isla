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
