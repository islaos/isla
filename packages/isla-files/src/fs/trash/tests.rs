//! Tests of the trash: info file encoding, trash and restore round trips,
//! the info file's Path kept inside its trash's reach, and the topdir
//! trash selection rules.

use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};

use super::dirs::{topdir_of, topdir_trash, trash_of};
use super::info::{info_text, parse_info};
use super::put::trash_into;
use super::restore::{checked_origin, forget, origin, restore_target};
use crate::fs::sys;

#[test]
fn info_file_encoding() {
    let text = info_text("/home/u/a b%c#ç.txt", "2024-05-06T07:08:09");
    assert_eq!(text, "[Trash Info]\nPath=/home/u/a%20b%25c%23%C3%A7.txt\nDeletionDate=2024-05-06T07:08:09\n");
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
fn restore_refuses_dot_dot() {
    let home = Path::new("/home/u/.local/share/Trash");
    assert!(checked_origin(Path::new("/home/u/../root/.ssh/x"), home).is_err());
    assert!(checked_origin(Path::new("docs/../../x"), home).is_err());
    assert_eq!(checked_origin(Path::new("/home/u/./a.png"), home).unwrap(), Path::new("/home/u/a.png"));

    // A topdir trash's info file rewritten to climb out: the job fails.
    let top = tempfile::tempdir().unwrap();
    let file = top.path().join("x.png");
    std::fs::write(&file, "x").unwrap();
    let trash = topdir_trash(top.path(), sys::uid(), true).unwrap();
    let item = trash_into(&file, &trash, Some(top.path())).unwrap();
    let info = trash.join("info/x.png.trashinfo");
    std::fs::write(&info, info_text("../../etc/x.png", "2024-05-06T07:08:09")).unwrap();
    assert!(origin(&item).is_err());
    assert!(restore_target(&item).is_err());
}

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
