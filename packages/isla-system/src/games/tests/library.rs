//! The library: appmanifests parsed, Steam's tools skipped, each game's
//! listed sorted across libraries.

use std::path::Path;

use serde_json::json;

use super::Tree;
use crate::games::library::{App, list, manifest, tool};

fn acf(appid: &str, name: &str, dir: &str) -> Vec<u8> {
    format!("\"AppState\"\n{{\n\t\"appid\"\t\t\"{appid}\"\n\t\"name\"\t\t\"{name}\"\n\t\"installdir\"\t\t\"{dir}\"\n}}\n")
        .into_bytes()
}

#[test]
fn manifests_parse_and_tools_are_skipped() {
    let lib = Path::new("/lib");
    let app = manifest(&acf("949230", "Cities: Skylines II", "Cities Skylines II"), lib).unwrap();
    assert_eq!(
        app,
        App {
            appid: "949230".into(),
            name: "Cities: Skylines II".into(),
            dir: "/lib/steamapps/common/Cities Skylines II".into()
        }
    );
    assert!(manifest(&acf("94x", "A", "a"), lib).is_none());
    assert!(manifest(&acf("1", "A", "../a"), lib).is_none());
    assert!(manifest(&acf("1", "A", ".."), lib).is_none());
    assert!(manifest(&acf("1", "A", ""), lib).is_none());
    assert!(manifest(b"\"AppState\" {", lib).is_none());
    assert_eq!(manifest(&acf("1", "", "dirname"), lib).unwrap().name, "dirname");
    for (appid, name) in [
        ("2805730", "Proton 9.0"),
        ("1628350", "Steam Linux Runtime 3.0 (sniper)"),
        ("228980", "Steamworks Common Redistributables"),
        ("228980", "Anything"),
        ("1", "Steamworks Shared"),
    ] {
        assert!(tool(&manifest(&acf(appid, name, "x"), lib).unwrap()), "{name}");
    }
    assert!(!tool(&manifest(&acf("1", "Cities: Skylines II", "x"), lib).unwrap()));
}

#[test]
fn the_library_lists_games_sorted() {
    let tree = Tree::new("library");
    let root = tree.path("steam");
    let ssd = tree.path("ssd");
    let vdf = format!(
        "\"libraryfolders\"\n{{\n\"0\"\n{{\n\"path\" \"{}\"\n}}\n\"1\"\n{{\n\"path\" \"{}\"\n}}\n\"2\"\n{{\n\"path\" \"{}\"\n}}\n}}\n",
        root.display(),
        ssd.display(),
        tree.path("gone").display()
    );
    tree.write("steam/steamapps/libraryfolders.vdf", vdf.as_bytes());
    tree.write(
        "steam/steamapps/appmanifest_228980.acf",
        &acf("228980", "Steamworks Common Redistributables", "R"),
    );
    tree.write("steam/steamapps/appmanifest_10.acf", &acf("10", "beta game", "Beta"));
    tree.write("steam/steamapps/common/Beta/beta.exe", b"x");
    tree.write(
        "ssd/steamapps/appmanifest_949230.acf",
        &acf("949230", "Cities: Skylines II", "Cities Skylines II"),
    );
    tree.write("ssd/steamapps/common/Cities Skylines II/Cities2.exe", &[0; 64]);
    tree.write("ssd/steamapps/appmanifest_2805730.acf", &acf("2805730", "Proton 9.0", "Proton 9.0"));
    tree.write("ssd/steamapps/appmanifest_10.acf", &acf("10", "beta game copy", "Beta"));
    tree.write("ssd/steamapps/appmanifest_20.acf", &acf("20", "Alpha", "Alpha"));
    let reply = list(Some(&root));
    let dir =
        |lib: &str, game: &str| tree.path(&format!("{lib}/steamapps/common/{game}")).display().to_string();
    assert_eq!(
        reply,
        json!({ "steam": true, "truncated": false, "games": [
            { "appid": "20", "name": "Alpha", "dir": dir("ssd", "Alpha"), "exes": [] },
            { "appid": "10", "name": "beta game", "dir": dir("steam", "Beta"), "exes": [{ "exe": "beta", "wine": true }] },
            { "appid": "949230", "name": "Cities: Skylines II", "dir": dir("ssd", "Cities Skylines II"),
              "exes": [{ "exe": "Cities2", "wine": true }] },
        ]})
    );
    assert_eq!(list(None), json!({ "steam": false, "games": [], "truncated": false }));
}
