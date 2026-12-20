// Tests of destinations kept out of other backups' folders.

use super::*;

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

#[test]
fn packs_into_the_accounts_repository() {
    let dir = tempfile::tempdir().unwrap();
    let folder = |path: &str| {
        let path = dir.path().join(path);
        std::fs::create_dir_all(&path).unwrap();
        path
    };
    let (videos, code) = (folder("Videos"), folder("code"));
    let mut config = Config::default();
    let draft =
        json!({ "source": videos, "remote": "gdrive-pessoal", "mode": "packed", "dest": "Elsewhere" });
    let packed = save(&mut config, draft.clone()).unwrap();
    assert_eq!((packed.dest.as_str(), packed.mode), ("Backup/Packed", Mode::Packed));
    // Packed backups share the repository, even of the same folder.
    let again = save(&mut config, json!({ "source": code, "remote": "gdrive-pessoal", "mode": "packed" }));
    assert_eq!(again.unwrap().dest, "Backup/Packed");
    assert_eq!(save(&mut config, draft.clone()).unwrap().dest, "Backup/Packed");
    // A Copy or Mirror stays out of the repository, and out of its parent
    // while a packed backup uses it; `Older versions` beside it is free.
    let copy = |dest: &str, config: &Config| {
        let draft = json!({ "source": code, "remote": "gdrive-pessoal", "dest": dest });
        save(&mut config.clone(), draft).map_err(|e| e.to_string())
    };
    let holds = "Drive folder Backup/Packed holds the packed backups";
    assert_eq!(copy("Backup/Packed", &Config::default()).unwrap_err(), holds);
    assert_eq!(copy("Backup/Packed/x", &Config::default()).unwrap_err(), holds);
    assert!(copy("Backup", &config).unwrap_err().starts_with("Drive folder overlaps"));
    assert_eq!(copy("Backup/Older versions", &config).unwrap().dest, "Backup/Older versions");
    assert_eq!(copy("Backup/Packed 2", &config).unwrap().dest, "Backup/Packed 2");
    // A Mirror never holds the repository, even with no packed backup here
    // (another machine's, or one stopped): its sync would move it away.
    let mirror = json!({ "source": code, "remote": "gdrive-pessoal", "dest": "Backup", "mode": "mirror" });
    let refused = save(&mut Config::default(), mirror).map_err(|e| e.to_string());
    assert_eq!(refused.unwrap_err(), holds);
    assert_eq!(copy("Backup", &Config::default()).unwrap().dest, "Backup");
    // A packed backup cannot go where a Copy's folder holds the repository.
    let mut copies = Config::default();
    save(&mut copies, json!({ "source": code, "remote": "gdrive-pessoal", "dest": "Backup" })).unwrap();
    assert!(save(&mut copies, draft.clone()).is_err());
    // Without a password, no packed backup.
    let refused =
        edit::save(&mut Config::default(), Draft::parse(&draft).unwrap(), "desk", &accounts(), false, 0);
    assert_eq!(refused.unwrap_err().to_string(), "Packed backups need a repository password");
}
