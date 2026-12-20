// Tests of Drive listings and their annotations.

use super::*;

#[test]
fn lists_drive_entries() {
    let dir = DrivePath::parse("drive:gdrive-pessoal/Backup/desk").unwrap();
    let all = entries(&dir, &items(&lsjson()), true);
    assert_eq!(all.len(), 5);
    let shown = entries(&dir, &items(&lsjson()), false);
    assert_eq!(shown.len(), 4);
    let folder = &shown[0];
    assert_eq!(folder["path"], "drive:gdrive-pessoal/Backup/desk/Documents");
    assert_eq!(folder["parent"], "drive:gdrive-pessoal/Backup/desk");
    assert_eq!(
        (folder["dir"].as_bool(), folder["size"].as_i64(), folder["kind"].as_str()),
        (Some(true), Some(0), Some("folder"))
    );
    assert_eq!(folder["mtime"], 1_793_361_600);
    assert_eq!((shown[2]["size"].as_i64(), shown[2]["kind"].as_str()), (Some(0), Some("document")));
    assert_eq!(
        (shown[3]["size"].as_i64(), shown[3]["kind"].as_str(), shown[3]["mime"].as_str()),
        (Some(1234), Some("image"), Some("image/png"))
    );
    assert_eq!((shown[3]["items"].as_i64(), shown[3]["thumb"].as_str()), (Some(-1), Some("")));
}

#[test]
fn marks_backup_destinations_and_older_versions() {
    let dir = DrivePath::parse("drive:gdrive-pessoal/Backup/desk").unwrap();
    let mut listed = entries(&dir, &items(&lsjson()), false);
    annotate(&mut listed, &dir, &[backup("Backup/desk/Documents")]);
    assert_eq!(listed[0]["backup"], json!({"id": "k3f9", "source": "/home/u/Documents", "mode": "copy"}));
    assert_eq!(listed[1]["olderVersions"], true);
    assert!(listed[3].get("backup").is_none() && listed[3].get("olderVersions").is_none());
    // Another account's backup, or a folder elsewhere, marks nothing.
    let mut other = entries(&dir, &items(&lsjson()), false);
    annotate(
        &mut other,
        &dir,
        &[Backup { remote: "gdrive-trabalho".into(), ..backup("Backup/desk/Documents") }],
    );
    assert!(other[0].get("backup").is_none() && other[1].get("olderVersions").is_none());
    let root = DrivePath::parse("drive:gdrive-pessoal").unwrap();
    let mut top = entries(&root, &items(&lsjson()), false);
    annotate(&mut top, &root, &[backup("Backup/desk/Documents")]);
    assert!(top[0].get("backup").is_none() && top[1].get("olderVersions").is_none());
}

#[test]
fn marks_the_packed_repository() {
    let folders = json!([
        {"Name": "Packed", "IsDir": true, "Size": -1, "ModTime": "2026-11-01T12:00:00Z"},
        {"Name": "desk", "IsDir": true, "Size": -1, "ModTime": "2026-11-01T12:00:00Z"},
    ]);
    let listed = |path: &str| {
        let dir = DrivePath::parse(path).unwrap();
        (entries(&dir, &items(folders.as_array().unwrap()), false), dir)
    };
    let (mut backup_dir, dir) = listed("drive:gdrive-pessoal/Backup");
    let packed = Backup { mode: Mode::Packed, ..backup("Backup/Packed") };
    annotate(&mut backup_dir, &dir, &[packed]);
    let asked = std::cell::RefCell::new(Vec::new());
    mark_packed(&mut backup_dir, &dir, &|repo| {
        asked.borrow_mut().push(repo.to_string());
        true
    });
    assert_eq!(asked.borrow().as_slice(), ["drive:gdrive-pessoal/Backup/Packed"]);
    // Packed backups mark no destination: the repository is everyone's.
    assert_eq!(backup_dir[0].get("backup"), None);
    assert_eq!((&backup_dir[0]["packed"], backup_dir[1].get("packed")), (&json!(true), None));
    // Without restic's config inside, or elsewhere, nothing.
    let (mut empty, dir) = listed("drive:gdrive-pessoal/Backup");
    mark_packed(&mut empty, &dir, &|_| false);
    assert_eq!(empty[0].get("packed"), None);
    let (mut deeper, dir) = listed("drive:gdrive-pessoal/Backup/desk");
    mark_packed(&mut deeper, &dir, &|_| panic!("only Backup holds the repository"));
    assert_eq!(deeper[0].get("packed"), None);
}

#[test]
fn refuses_writes_into_the_packed_repository() {
    let at = |path: &str| DrivePath::new("gdrive-pessoal", path);
    for inside in ["Backup/Packed", "Backup/Packed/data", "Backup/Packed/keys/x"] {
        let refused = refuse_repository(&at(inside)).unwrap_err();
        assert_eq!(refused.to_string(), "Drive folder Backup/Packed holds the packed backups");
    }
    for outside in ["", "Backup", "Backup/Packed backups", "Backup/desk/Packed"] {
        assert!(refuse_repository(&at(outside)).is_ok(), "{outside}");
    }
    // Refused before rclone runs.
    assert!(mkdir(&at("Backup/Packed"), "config").is_err());
}
