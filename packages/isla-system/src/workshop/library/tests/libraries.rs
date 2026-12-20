//! The watch set, and an item found in two libraries.

use std::os::unix::fs::symlink;
use std::path::PathBuf;

use super::{C, Tree, list, video};
use crate::workshop::library::targets;

#[test]
fn the_watch_set_covers_what_may_change() {
    let tree = Tree::new("targets");
    let d = tree.0.display();
    let vdf = format!(
        "\"libraryfolders\" {{ \"0\" {{ \"path\" \"{d}/lib\" \"apps\" {{ \"431960\" \"1\" }} }}\n\
         \"1\" {{ \"path\" \"{d}/fresh\" \"apps\" {{ \"431960\" \"1\" }} }}\n\
         \"2\" {{ \"path\" \"{d}/media/SDDA/SteamLibrary\" \"apps\" {{ \"431960\" \"1\" }} }}\n\
         \"3\" {{ \"path\" \"{d}/other\" \"apps\" {{ \"730\" \"1\" }} }} }}"
    );
    tree.write("root/steamapps/libraryfolders.vdf", vdf.as_bytes());
    tree.write(&format!("{C}/1/media/clips/a.mp4"), b"mp4");
    symlink(tree.0.join("outside"), tree.0.join(format!("{C}/2"))).unwrap();
    std::fs::create_dir_all(tree.0.join("fresh/steamapps")).unwrap();
    std::fs::create_dir_all(tree.0.join("media")).unwrap();
    std::fs::create_dir_all(tree.0.join("other")).unwrap();
    let got = targets::targets(&tree.0.join("root"), &|| false);
    let want: Vec<(String, Vec<&str>)> = vec![
        ("root/steamapps".into(), vec!["libraryfolders.vdf", "appmanifest_431960.acf"]),
        ("fresh/steamapps".into(), vec!["workshop"]),
        ("media".into(), vec!["SDDA"]),
        (C.into(), vec![]),
        (format!("{C}/1"), vec![]),
        (format!("{C}/1/media"), vec![]),
        (format!("{C}/1/media/clips"), vec![]),
    ];
    let got_dirs: Vec<(PathBuf, Vec<String>)> =
        got.dirs.iter().map(|t| (t.dir.clone(), t.only.clone())).collect();
    let want: Vec<(PathBuf, Vec<String>)> =
        want.into_iter().map(|(p, o)| (tree.0.join(p), o.into_iter().map(String::from).collect())).collect();
    assert_eq!(
        got_dirs, want,
        "names that count; content dirs before items; never a link or a non WE library"
    );
    assert!(got.mounts, "a library holds Wallpaper Engine");
    let states: Vec<&str> = got.states.iter().map(|(_, s)| *s).collect();
    assert_eq!(states, ["ok", "ok", "unmounted"]);
    assert_eq!(targets::states(&tree.0.join("root")), got.states, "the mount check reads the same");
    let stopped = targets::targets(&tree.0.join("root"), &|| true);
    assert!(stopped.dirs.len() < got.dirs.len(), "a stopped walk ends early");
}

#[test]
fn an_item_in_two_libraries_is_listed_once_playable_first() {
    let tree = Tree::new("twice");
    let d = tree.0.display();
    let vdf = format!(
        "\"libraryfolders\" {{ \"0\" {{ \"path\" \"{d}/a\" \"apps\" {{ \"431960\" \"1\" }} }}\n\
         \"1\" {{ \"path\" \"{d}/b\" \"apps\" {{ \"431960\" \"1\" }} }} }}"
    );
    tree.write("root/steamapps/libraryfolders.vdf", vdf.as_bytes());
    let content = |lib: &str| format!("{lib}/steamapps/workshop/content/431960");
    std::fs::create_dir_all(tree.0.join(format!("{}/7", content("a")))).unwrap();
    tree.write(&format!("{}/7/project.json", content("b")), video("rain.mp4").as_bytes());
    tree.write(&format!("{}/7/rain.mp4", content("b")), b"mp4");
    tree.write(&format!("{}/8/project.json", content("a")), video("gone.mp4").as_bytes());
    tree.write(&format!("{}/8/project.json", content("b")), video("gone.mp4").as_bytes());
    let reply = list(Some(&tree.0.join("root")));
    let items = reply["items"].as_array().unwrap();
    let ids: Vec<&str> = items.iter().map(|i| i["id"].as_str().unwrap()).collect();
    assert_eq!(ids, ["7", "8"]);
    assert_eq!(items[0]["playable"], true, "b's playable copy, not a's empty folder");
    assert_eq!(items[1]["library"], format!("{d}/a"), "neither plays: the first library's");
}
