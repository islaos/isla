//! Tests of the drafts: their defaults, the account and Drive path
//! checks, and destinations kept out of other backups' folders.

use serde_json::json;

use super::super::config::{Backup, Config, Mode};
use super::edit::{self, Draft};

const ACCOUNTS: &[&str] = &["gdrive-pessoal", "gdrive-trabalho"];

fn accounts() -> Vec<String> {
    ACCOUNTS.iter().map(|a| a.to_string()).collect()
}

/// Saves `value` as a draft into `config`, packed backups available.
fn save(config: &mut Config, value: serde_json::Value) -> anyhow::Result<Backup> {
    edit::save(config, Draft::parse(&value).unwrap(), "desk", &accounts(), true, 1_700_000_000)
}

#[test]
fn saves_drafts_with_defaults() {
    let dir = tempfile::tempdir().unwrap();
    let source = dir.path().join("Documents");
    std::fs::create_dir(&source).unwrap();
    let mut config = Config::default();
    let made = save(&mut config, json!({ "source": source, "remote": "gdrive-pessoal" })).unwrap();
    assert_eq!(made.id.len(), 4);
    assert_eq!(
        (made.dest.as_str(), made.daily.as_str(), made.mode),
        ("Backup/desk/Documents", "03:00", Mode::Copy)
    );
    assert_eq!(made.created, 1_700_000_000);
    let change = json!({ "id": made.id, "mode": "mirror", "daily": "", "dest": "/Elsewhere/Docs/" });
    let changed =
        edit::save(&mut config, Draft::parse(&change).unwrap(), "desk", &accounts(), true, 0).unwrap();
    assert_eq!(
        (changed.dest.as_str(), changed.daily.as_str(), changed.mode),
        ("Elsewhere/Docs", "", Mode::Mirror)
    );
    assert_eq!((changed.created, config.backups.len()), (1_700_000_000, 1));
    let bad = |value| save(&mut Config::default(), value).is_err();
    assert!(bad(json!({ "source": "/nowhere/at/all", "remote": "gdrive-pessoal" })));
    assert!(bad(json!({ "source": source, "remote": "" })));
    assert!(bad(json!({ "source": source, "remote": "gdrive-pessoal", "daily": "3am" })));
    assert!(bad(json!({ "id": "none", "source": source, "remote": "gdrive-pessoal" })));
    assert!(Draft::parse(&json!({ "mode": "bisync" })).is_err());
}

#[test]
fn checks_accounts_and_drive_paths() {
    let dir = tempfile::tempdir().unwrap();
    let bad = |remote: &str, dest: &str| {
        let draft = json!({ "source": dir.path(), "remote": remote, "dest": dest });
        save(&mut Config::default(), draft).map_err(|e| e.to_string())
    };
    assert_eq!(bad("photos", "Docs").unwrap_err(), "not an account: photos");
    assert!(bad("gdrive-pessoal", "Backup/../Docs").unwrap_err().starts_with("not a Drive path"));
    assert!(bad("gdrive-pessoal", "./Docs").is_err());
    assert_eq!(bad("gdrive-trabalho", "Backup//Docs/").unwrap().dest, "Backup/Docs");
}

#[path = "edit/placement_tests.rs"]
mod placement;
