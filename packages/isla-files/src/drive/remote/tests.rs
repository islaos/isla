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

mod listing;
