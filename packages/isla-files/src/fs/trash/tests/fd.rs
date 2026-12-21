// Tests of restoring through folder fds: a drive's trash folders and info
// file swapped for links, and item names that are not one plain name.

use std::os::unix::fs::symlink;

use super::super::beneath::{open_existing, open_sub};
use super::super::fd_restore::restore;
use super::topdir::trashed_below_real;
use super::*;

const DATE: &str = "2024-05-06T07:08:09";

#[test]
fn restore_refuses_a_linked_files_folder() {
    let (top, trash, item) = trashed_below_real();
    let away = tempfile::tempdir().unwrap();
    std::fs::write(away.path().join("x.png"), "secret").unwrap();
    std::fs::rename(trash.join("files"), trash.join("files.real")).unwrap();
    symlink(away.path(), trash.join("files")).unwrap();
    assert!(restore_beneath(&item).is_err());
    assert!(!top.path().join("real/x.png").exists());
    assert_eq!(std::fs::read_to_string(away.path().join("x.png")).unwrap(), "secret");
    assert!(trash.join("files.real/x.png").exists());
}

#[test]
fn restore_refuses_a_linked_trash_folder() {
    let (top, trash, item) = trashed_below_real();
    let real = top.path().join("moved-trash");
    std::fs::rename(&trash, &real).unwrap();
    symlink(&real, &trash).unwrap();
    assert!(restore_beneath(&item).is_err());
    assert!(!top.path().join("real/x.png").exists());
    assert!(real.join("files/x.png").exists());
}

#[test]
fn restore_refuses_names_that_are_not_one_plain_name() {
    let (top, trash, item) = trashed_below_real();
    let trash_fd = open_existing(top.path(), trash.strip_prefix(top.path()).unwrap()).unwrap();
    let files = open_sub(&trash_fd, "files").unwrap();
    let origin = top.path().join("real/y.png");
    for name in ["..", ".", "", "a/b", "../x.png", "files/x.png", "x.png/"] {
        assert!(restore(&files, name, top.path(), &origin).is_err(), "{name:?}");
    }
    assert!(item.exists());
    assert!(!origin.exists());
    // The plain name still restores.
    assert_eq!(restore(&files, "x.png", top.path(), &origin).unwrap(), origin);
    assert!(origin.exists());
}

#[test]
fn restore_refuses_a_linked_info_file() {
    let (top, trash, item) = trashed_below_real();
    let away = tempfile::tempdir().unwrap();
    let planted = away.path().join("x.png.trashinfo");
    std::fs::write(&planted, info_text("real/x.png", DATE)).unwrap();
    let info = trash.join("info/x.png.trashinfo");
    std::fs::remove_file(&info).unwrap();
    symlink(&planted, &info).unwrap();
    assert!(restore_beneath(&item).is_err());
    assert!(item.exists());
    assert!(!top.path().join("real/x.png").exists());
}
