//! Tests of the trash: info file encoding, trash and restore round trips,
//! the info file's Path kept inside its trash's reach, and the topdir
//! trash selection rules.

use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};

use super::beneath::open_dir_beneath;
use super::dirs::{topdir_of, topdir_trash, trash_of};
use super::info::{info_text, parse_info};
use super::put::trash_into;
use super::restore::{checked_origin, forget, origin, restore_beneath, restore_target};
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

mod fd;
mod topdir;
