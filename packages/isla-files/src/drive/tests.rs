//! Tests of Drive paths and the drive.json config.

use super::config::{self, Account, Backup, Config, Mode, default_label};
use super::path::{DrivePath, is_drive, refuse};

#[test]
fn parses_drive_paths() {
    let root = DrivePath::parse("drive:gdrive-pessoal").unwrap();
    assert_eq!(root, DrivePath { remote: "gdrive-pessoal".into(), path: String::new() });
    assert_eq!(root.target(), "gdrive-pessoal:");
    assert_eq!(root.to_string(), "drive:gdrive-pessoal");
    let deep = DrivePath::parse("drive:gdrive-pessoal/Backup/desk/Documents").unwrap();
    assert_eq!(deep.path, "Backup/desk/Documents");
    assert_eq!(deep.target(), "gdrive-pessoal:Backup/desk/Documents");
    assert_eq!(deep.name(), "Documents");
    assert_eq!(deep.parent().to_string(), "drive:gdrive-pessoal/Backup/desk");
    assert_eq!(root.parent(), root);
    assert_eq!(root.join("Fotos").to_string(), "drive:gdrive-pessoal/Fotos");
    // A trailing or doubled slash names the same folder.
    assert_eq!(DrivePath::parse("drive:r/a//b/").unwrap().path, "a/b");
}

#[test]
fn refuses_bad_drive_paths() {
    for bad in ["drive:", "drive:/x", "/home/u", "drive:a:b/c", "drive:r/../x"] {
        assert!(DrivePath::parse(bad).is_err(), "{bad}");
    }
    assert!(is_drive("drive:r") && !is_drive("/drive:r"));
    assert!(refuse("drive:r/a").is_err());
    assert!(refuse("/home/u").is_ok() && refuse("trash:").is_ok());
}

#[test]
fn labels_default_from_the_remote_name() {
    assert_eq!(default_label("gdrive-pessoal"), "Pessoal");
    assert_eq!(default_label("drive-trabalho"), "Trabalho");
    assert_eq!(default_label("ernesto"), "Ernesto");
    assert_eq!(default_label("gdrive-"), "Gdrive-");
    let mut config = Config::default();
    config.accounts.insert("gdrive-x".into(), Account { label: "Work".into() });
    assert_eq!(config.label("gdrive-x"), "Work");
    assert_eq!(config.label("gdrive-y"), "Y");
}

#[test]
fn config_round_trips() {
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("isla/drive.json");
    assert_eq!(config::load_from(&file), Config::default());
    let mut config = Config::default();
    config.accounts.insert("gdrive-pessoal".into(), Account { label: "Pessoal".into() });
    config.backups.push(Backup {
        id: "k3f9".into(),
        source: "/home/u/Documents".into(),
        remote: "gdrive-pessoal".into(),
        dest: "Backup/desk/Documents".into(),
        mode: Mode::Mirror,
        daily: "03:00".into(),
        created: 1_700_000_000,
    });
    config::save_to(&file, &config).unwrap();
    assert_eq!(config::load_from(&file), config);
    let raw: serde_json::Value = serde_json::from_slice(&std::fs::read(&file).unwrap()).unwrap();
    assert_eq!(raw["accounts"]["gdrive-pessoal"]["label"], "Pessoal");
    assert_eq!(raw["backups"][0]["mode"], "mirror");
    assert_eq!(raw["backups"][0]["daily"], "03:00");
    // A damaged file reads as empty but is never written over.
    std::fs::write(&file, "{").unwrap();
    assert_eq!(config::load_from(&file), Config::default());
    assert!(config::read(&file).is_err());
}
