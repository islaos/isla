//! Tests of the drafts: their defaults, the account and Drive path
//! checks, and destinations kept out of other backups' folders.

use serde_json::json;

use super::super::config::{Backup, Config, Mode};
use super::edit::{self, Draft};

const ACCOUNTS: &[&str] = &["gdrive-pessoal", "gdrive-trabalho"];

fn accounts() -> Vec<String> {
    ACCOUNTS.iter().map(|a| a.to_string()).collect()
}

/// Saves `value` as a draft into `config`.
fn save(config: &mut Config, value: serde_json::Value) -> anyhow::Result<Backup> {
    edit::save(config, Draft::parse(&value).unwrap(), "desk", &accounts(), 1_700_000_000)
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
    let changed = edit::save(&mut config, Draft::parse(&change).unwrap(), "desk", &accounts(), 0).unwrap();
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

#[test]
fn keeps_backups_out_of_each_other() {
    let dir = tempfile::tempdir().unwrap();
    let folder = |path: &str| {
        let path = dir.path().join(path);
        std::fs::create_dir_all(&path).unwrap();
        path
    };
    let (work, notes) = (folder("work/docs"), folder("notes/docs"));
    let mut config = Config::default();
    let first = save(&mut config, json!({ "source": work, "remote": "gdrive-pessoal" })).unwrap();
    assert_eq!(first.dest, "Backup/desk/docs");
    // The same folder name gets the next free default.
    let second =
        save(&mut config, json!({ "source": notes, "remote": "gdrive-pessoal", "dest": "" })).unwrap();
    assert_eq!(second.dest, "Backup/desk/docs 2");
    // Another account is another Drive.
    let other = save(&mut config, json!({ "source": notes, "remote": "gdrive-trabalho" })).unwrap();
    assert_eq!(other.dest, "Backup/desk/docs");
    let refused = |dest: &str| {
        let draft = json!({ "source": folder("x"), "remote": "gdrive-pessoal", "dest": dest });
        save(&mut config.clone(), draft).map_err(|e| e.to_string())
    };
    let named = format!("Drive folder overlaps the backup of {}", work.display());
    for dest in
        ["Backup/desk/docs", "Backup/desk", "Backup", "Backup/desk/docs/inner", "Backup/desk/Older versions"]
    {
        assert_eq!(refused(dest).unwrap_err(), named, "{dest}");
    }
    assert!(refused("Backup/desk/Older versions/2026-11-03").is_err());
    assert_eq!(refused("Backup/desk/docs 3").unwrap().dest, "Backup/desk/docs 3");
    assert_eq!(refused("Backup/desk/docsy").unwrap().dest, "Backup/desk/docsy");
    // A destination whose own `Older versions` would hold another's.
    let mut nested = Config::default();
    save(&mut nested, json!({ "source": work, "remote": "gdrive-pessoal", "dest": "A/Older versions/x" }))
        .unwrap();
    assert!(
        save(&mut nested, json!({ "source": notes, "remote": "gdrive-pessoal", "dest": "A/B" })).is_err()
    );
    // Editing a backup does not collide with itself.
    let moved = json!({ "id": first.id, "dest": "Backup/desk/docs/" });
    assert_eq!(save(&mut config, moved).unwrap().dest, "Backup/desk/docs");
}
