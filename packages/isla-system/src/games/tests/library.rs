//! The library: appmanifests parsed, Steam's tools skipped, each game's
//! exes found and ordered, helpers and links left out.

use std::os::unix::fs::symlink;
use std::path::Path;

use serde_json::json;

use super::{Tree, chmod};
use crate::games::exes;
use crate::games::library::{App, list, manifest, tool};

fn acf(appid: &str, name: &str, dir: &str) -> Vec<u8> {
    format!("\"AppState\"\n{{\n\t\"appid\"\t\t\"{appid}\"\n\t\"name\"\t\t\"{name}\"\n\t\"installdir\"\t\t\"{dir}\"\n}}\n")
        .into_bytes()
}

/// An ELF header's start, padded to `size` bytes.
fn elf(size: usize) -> Vec<u8> {
    let mut bytes = b"\x7fELF\x02\x01\x01".to_vec();
    bytes.resize(size, 0);
    bytes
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
fn exes_are_ordered_and_helpers_left_out() {
    let tree = Tree::new("exes");
    tree.write("Game.exe", &[0; 100]);
    std::fs::create_dir_all(tree.path("Game_Data")).unwrap();
    tree.write("Huge.exe", &[0; 5000]);
    tree.write("bin/Tool.EXE", &[0; 9000]);
    tree.write("bin/x64/Deep.exe", &[0; 50]);
    tree.write("bin/x64/too/Deeper.exe", &[0; 99999]);
    tree.write("UnityCrashHandler64.exe", &[0; 10]);
    tree.write("unins000.exe", &[0; 10]);
    tree.write("vc_redist.x64.exe", &[0; 10]);
    tree.write("_CommonRedist/setup.exe", &[0; 10]);
    tree.write("Redist/other.exe", &[0; 10]);
    tree.write("crashpad_handler.exe", &[0; 10]);
    chmod(&tree.write("game.x86_64", &elf(3000)), 0o755);
    chmod(&tree.write("libfoo.so", &elf(4000)), 0o755);
    chmod(&tree.write("libbar.so.1", &elf(4000)), 0o755);
    tree.write("notexec", &elf(4000));
    chmod(&tree.write("script.sh", b"#!/bin/sh\n"), 0o755);
    symlink(tree.path("Huge.exe"), tree.path("Link.exe")).unwrap();
    symlink(tree.path("bin"), tree.path("linkdir")).unwrap();
    let found: Vec<(String, bool)> = exes::find(&tree.0).into_iter().map(|e| (e.exe, e.wine)).collect();
    let expected = [("Game", true), ("Huge", true), ("game.x86_64", false), ("Tool", true), ("Deep", true)];
    let expected: Vec<(String, bool)> = expected.iter().map(|(e, w)| (e.to_string(), *w)).collect();
    assert_eq!(found, expected);
}

#[test]
fn at_most_eight_exes() {
    let tree = Tree::new("eight");
    for k in 0..12 {
        tree.write(&format!("e{k:02}.exe"), &vec![0; 100 + k]);
    }
    let found = exes::find(&tree.0);
    assert_eq!(found.len(), 8);
    assert_eq!(found[0].exe, "e11");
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
