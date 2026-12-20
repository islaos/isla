//! What `gamesSet` does to the files already there: the file names, stale
//! Isla files, hand-written ones and links.

use std::os::unix::fs::symlink;

use serde_json::json;

use super::Tree;
use crate::games::apply::{self, Applied};
use crate::games::render::HEADER;
use crate::games::settings::Settings;

fn with_exceptions(limit: u32) -> Settings {
    let doc = json!({
        "limit": limit, "method": "early",
        "overlay": { "shown": true, "preset": "fps", "position": "top-left" },
        "exceptions": [
            { "appid": "949230", "name": "Cities: Skylines II", "exe": "Cities2", "wine": true, "limit": 0 },
            { "appid": "1", "name": "Native", "exe": "game.x86_64", "wine": false, "limit": 30 }
        ]
    });
    Settings::parse(&doc).unwrap()
}

#[test]
fn set_writes_wine_and_native_files_and_settings() {
    let tree = Tree::new("set");
    let done = apply::apply(&tree.0, &with_exceptions(60)).unwrap();
    let files = vec!["MangoHud.conf".to_string(), "wine-Cities2.conf".into(), "game.x86_64.conf".into()];
    assert_eq!(done, Applied { files, removed: vec![], backed_up: vec![] });
    assert!(tree.read("MangoHud/MangoHud.conf").contains("\nfps_limit=60,0\n"));
    assert!(tree.read("MangoHud/wine-Cities2.conf").contains("\nfps_limit=0\n"));
    assert!(tree.read("MangoHud/game.x86_64.conf").contains("\nfps_limit=30,0\n"));
    assert_eq!(apply::load(&tree.0), with_exceptions(60));
    assert_eq!(tree.names("MangoHud").len(), 3, "no temp file left");
    // A missing or broken games.json gives the defaults.
    tree.write("isla/games.json", b"{\"limit\": 5000}");
    assert_eq!(apply::load(&tree.0), Settings::default());
    assert_eq!(apply::load(&tree.path("nowhere")), Settings::default());
}

#[test]
fn stale_files_go_only_when_isla_wrote_them() {
    let tree = Tree::new("stale");
    tree.write("MangoHud/wine-Old.conf", format!("{HEADER}\nfps=1\n").as_bytes());
    tree.write("MangoHud/wine-Mine.conf", b"# my own\nfps=1\n");
    tree.write("MangoHud/wine-Close.conf", format!("{HEADER} \nfps=1\n").as_bytes());
    tree.write("MangoHud/notes.txt", b"hello");
    let done = apply::apply(&tree.0, &with_exceptions(60)).unwrap();
    assert_eq!(done.removed, vec!["wine-Old.conf".to_string()]);
    let names = tree.names("MangoHud");
    for kept in ["wine-Mine.conf", "wine-Close.conf", "notes.txt", "wine-Cities2.conf"] {
        assert!(names.contains(&kept.to_string()), "{kept}");
    }
    assert!(!names.contains(&"wine-Old.conf".to_string()));
}

#[test]
fn hand_written_files_are_kept_as_bak_once() {
    let tree = Tree::new("bak");
    tree.write("MangoHud/MangoHud.conf", b"fps_limit=30\n");
    let done = apply::apply(&tree.0, &with_exceptions(60)).unwrap();
    assert_eq!(done.backed_up, vec!["MangoHud.conf.bak".to_string()]);
    assert_eq!(tree.read("MangoHud/MangoHud.conf.bak"), "fps_limit=30\n");
    // Isla's own file is replaced without a .bak.
    let again = apply::apply(&tree.0, &with_exceptions(90)).unwrap();
    assert!(again.backed_up.is_empty());
    // A new hand-written one with a .bak already there: the .bak is kept.
    tree.write("MangoHud/MangoHud.conf", b"fps_limit=20\n");
    let third = apply::apply(&tree.0, &with_exceptions(90)).unwrap();
    assert!(third.backed_up.is_empty());
    assert_eq!(tree.read("MangoHud/MangoHud.conf.bak"), "fps_limit=30\n");
    assert!(tree.read("MangoHud/MangoHud.conf").starts_with(HEADER));
}

#[test]
fn a_symlink_is_replaced_not_followed() {
    let tree = Tree::new("link");
    let store = tree.write("store/MangoHud.conf", b"fps_limit=0\n");
    std::fs::create_dir_all(tree.path("MangoHud")).unwrap();
    symlink(&store, tree.path("MangoHud/MangoHud.conf")).unwrap();
    let done = apply::apply(&tree.0, &with_exceptions(60)).unwrap();
    assert!(done.backed_up.is_empty() && done.removed.is_empty());
    let meta = std::fs::symlink_metadata(tree.path("MangoHud/MangoHud.conf")).unwrap();
    assert!(meta.is_file());
    assert_eq!(tree.read("store/MangoHud.conf"), "fps_limit=0\n");
    // A link to an Isla file is never deleted through it either.
    symlink(tree.path("MangoHud/MangoHud.conf"), tree.path("MangoHud/wine-Link.conf")).unwrap();
    let again = apply::apply(&tree.0, &with_exceptions(60)).unwrap();
    assert!(again.removed.is_empty());
}
