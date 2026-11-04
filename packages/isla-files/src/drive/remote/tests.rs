//! Tests of the accounts: remote names, listremotes, config dump and
//! config file output, new rclone.conf sections, `about` answers, Drive
//! listings with their annotations, and no writes into the packed
//! repository.

use serde_json::{Value, json};

use super::super::config::{Backup, Mode};
use super::super::path::DrivePath;
use super::super::rclone::Failure;
use super::about::{Usage, place, usage_from};
use super::accounts::{parse_conf_file, with_section};
use super::connect::{client_of, remote_name};
use super::copy::{mkdir, refuse_repository};
use super::list::{annotate, entries, items, mark_packed};
use super::parse_remotes;

#[test]
fn names_new_remotes_from_labels() {
    let taken = vec!["gdrive-pessoal".to_owned(), "gdrive-pessoal-2".to_owned(), "photos".to_owned()];
    assert_eq!(remote_name("Trabalho", &taken), "gdrive-trabalho");
    assert_eq!(remote_name("Pessoal", &taken), "gdrive-pessoal-3");
    assert_eq!(remote_name("  Meu Drive ", &taken), "gdrive-meu-drive");
    assert_eq!(remote_name("Família & Co", &[]), "gdrive-família--co");
    assert_eq!(remote_name("&&", &[]), "gdrive");
}

#[test]
fn reads_remotes_and_clients() {
    let text = "gdrive-pessoal:  drive\ngdrive-trabalho: drive\nphotos:          s3\n\n";
    let remotes = parse_remotes(text);
    assert_eq!(remotes.len(), 3);
    assert_eq!(remotes[0], ("gdrive-pessoal".to_owned(), "drive".to_owned()));
    assert_eq!(remotes[2].1, "s3");
    let dump = json!({
        "a-s3": {"type": "s3", "client_id": "nope", "client_secret": "nope"},
        "gdrive-pessoal": {"type": "drive", "scope": "drive", "token": "{}"},
        "gdrive-trabalho": {"type": "drive", "client_id": "id.apps", "client_secret": "s3cret"},
    });
    assert_eq!(client_of(&dump), Some(("id.apps".into(), "s3cret".into())));
    assert_eq!(client_of(&json!({"g": {"type": "drive"}})), None);
}

#[test]
fn writes_new_sections_into_rclone_conf() {
    let found = "Configuration file is stored at:\n/home/u/.config/rclone/rclone.conf\n";
    assert_eq!(parse_conf_file(found), Some("/home/u/.config/rclone/rclone.conf".into()));
    let missing = "Configuration file doesn't exist, but rclone will use this path:\n/h/rclone.conf\n";
    assert_eq!(parse_conf_file(missing), Some("/h/rclone.conf".into()));
    assert_eq!(parse_conf_file(""), None);
    let client = ("id.apps".to_owned(), "s3cret".to_owned());
    let old = "[photos]\ntype = s3";
    assert_eq!(
        with_section(old, "gdrive-casa", Some(&client)),
        "[photos]\ntype = s3\n\n[gdrive-casa]\ntype = drive\nscope = drive\nclient_id = id.apps\nclient_secret = s3cret\n"
    );
    assert_eq!(with_section("", "g", None), "[g]\ntype = drive\nscope = drive\n");
}

#[test]
fn keeps_about_answers() {
    let fresh = usage_from(
        &Usage::default(),
        Ok(r#"{"total":100,"used":40,"trashed":1,"other":10,"free":50}"#.into()),
    );
    assert_eq!((fresh.state, fresh.used, fresh.other, fresh.free, fresh.total), ("ok", 40, 10, 50, 100));
    let offline = usage_from(&fresh, Err(Failure::Offline));
    assert_eq!((offline.state, offline.used), ("offline", 40));
    assert_eq!(usage_from(&fresh, Err(Failure::SignedOut)).state, "signedOut");
    assert_eq!(usage_from(&fresh, Err(Failure::Error("x".into()))).state, "unknown");
    let place = place("gdrive-pessoal", "Pessoal", &fresh);
    assert_eq!(place["path"], "drive:gdrive-pessoal");
    assert_eq!((place["kind"].as_str(), place["icon"].as_str()), (Some("cloud"), Some("cloud")));
    assert_eq!((place["device"].as_str(), place["state"].as_str()), (Some("gdrive-pessoal"), Some("ok")));
    assert_eq!((place["mounted"].as_bool(), place["removable"].as_bool()), (Some(true), Some(false)));
    assert_eq!(Usage::default().state, "unknown");
}

fn lsjson() -> Vec<Value> {
    serde_json::from_value(json!([
        {"Path": "Documents", "Name": "Documents", "Size": -1, "MimeType": "inode/directory", "ModTime": "2026-10-30T12:00:00.000Z", "IsDir": true, "ID": "1"},
        {"Path": "Older versions", "Name": "Older versions", "Size": -1, "MimeType": "inode/directory", "ModTime": "2026-10-30T12:00:00.000Z", "IsDir": true, "ID": "2"},
        {"Path": "Notes.docx", "Name": "Notes.docx", "Size": -1, "MimeType": "application/vnd.openxmlformats-officedocument.wordprocessingml.document", "ModTime": "2026-10-30T12:00:00.000Z", "IsDir": false, "ID": "3"},
        {"Path": "a.png", "Name": "a.png", "Size": 1234, "MimeType": "image/png", "ModTime": "2026-10-30T12:00:00.000Z", "IsDir": false, "ID": "4"},
        {"Path": ".hidden", "Name": ".hidden", "Size": 1, "MimeType": "", "ModTime": "2026-10-30T12:00:00.000Z", "IsDir": false, "ID": "5"},
    ]))
    .unwrap()
}

fn backup(dest: &str) -> Backup {
    Backup {
        id: "k3f9".into(),
        source: "/home/u/Documents".into(),
        remote: "gdrive-pessoal".into(),
        dest: dest.into(),
        mode: Mode::Copy,
        daily: "03:00".into(),
        created: 0,
    }
}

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
