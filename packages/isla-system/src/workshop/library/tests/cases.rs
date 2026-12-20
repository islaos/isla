//! Every case's reason, the missing Steam, and the item cap.

use super::fixture::fixture;
use super::{C, Tree, by_id, list, reasons};
use crate::workshop::library::vdf;

#[test]
fn every_case_gets_its_reason() {
    let tree = Tree::new("cases");
    fixture(&tree);
    let reply = list(Some(&tree.0.join("root")));
    let want = [
        ("1", ""),
        ("2", ""),
        ("3", "scene"),
        ("4", "web"),
        ("5", "application"),
        ("6", "type"),
        ("7", "badFile"),
        ("8", "badFile"),
        ("9", "link"),
        ("10", "link"),
        ("11", "link"),
        ("12", "projectTooLarge"),
        ("13", "badJson"),
        ("14", "noProject"),
        ("15", "missingFile"),
        ("16", "tooLarge"),
        ("17", "notVideo"),
        ("18", "badJson"),
        ("19", "notVideo"),
        ("20", "link"),
        ("21", "badFile"),
        ("22", "notVideo"),
    ];
    let want: Vec<(String, String)> =
        want.iter().map(|(id, why)| (id.to_string(), why.to_string())).collect();
    assert_eq!(reasons(&reply), want);
    assert_eq!(reply["steam"], true);
    assert_eq!(reply["installed"], true);
    assert_eq!(reply["truncated"], false);
    let content = tree.0.join(C).display().to_string();
    assert!(reply.get("watch").is_none(), "watching is isla-system's own (targets)");
    let first = by_id(&reply, "1");
    assert_eq!(first["title"], "Rainy window");
    assert_eq!(first["path"], format!("{content}/./1/rain.mp4"));
    assert_eq!((first["playable"].as_bool(), first["size"].as_u64()), (Some(true), Some(3)));
    assert_eq!(by_id(&reply, "2")["path"], format!("{content}/./2/sub/clip.mp4"));
    assert_eq!(by_id(&reply, "10")["title"], "10", "the id when nothing was read");
    assert_eq!(by_id(&reply, "9")["path"], "");
    // Playable first, each part by title, case folded.
    let order: Vec<&str> =
        reply["items"].as_array().unwrap().iter().map(|i| i["id"].as_str().unwrap()).collect();
    assert_eq!(&order[..2], ["1", "2"], "Rainy window, then T");
    assert_eq!(first["search"], "rainy window video");
    assert_eq!(by_id(&reply, "2")["search"], "t video nature");
    assert_eq!(reply["stamp"].as_str().unwrap().len(), 16);
    assert_eq!(list(Some(&tree.0.join("root")))["stamp"], reply["stamp"], "the same tree, the same stamp");
    tree.write(&format!("{C}/15/gone.mp4"), b"mp4");
    let after = list(Some(&tree.0.join("root")));
    assert_ne!(after["stamp"], reply["stamp"], "a missing video arrived");
    assert_eq!(by_id(&after, "15")["playable"], true);
    let states: Vec<&str> =
        reply["libraries"].as_array().unwrap().iter().map(|l| l["state"].as_str().unwrap()).collect();
    assert_eq!(states, ["ok", "unmounted"]);
    assert_eq!(reply["libraries"][1]["we"], false);
}

#[test]
fn no_vdf_is_no_steam() {
    let tree = Tree::new("nosteam");
    let reply = list(Some(&tree.0));
    assert_eq!((reply["steam"].as_bool(), reply["installed"].as_bool()), (Some(false), Some(false)));
    assert_eq!(list(None)["steam"], false);
    let huge = format!("\"libraryfolders\" {{ \"a\" \"{}\" }}", "x".repeat(vdf::MAX_SIZE));
    tree.write("steamapps/libraryfolders.vdf", huge.as_bytes());
    assert_eq!(list(Some(&tree.0))["steam"], false, "over 1 MiB");
}

#[test]
fn past_2000_items_the_list_is_cut() {
    let tree = Tree::new("many");
    let vdf = format!("\"libraryfolders\" {{ \"0\" {{ \"path\" \"{}/lib\" }} }}", tree.0.display());
    tree.write("root/steamapps/libraryfolders.vdf", vdf.as_bytes());
    for id in 1..=2001 {
        std::fs::create_dir_all(tree.0.join(format!("{C}/{id}"))).unwrap();
    }
    let reply = list(Some(&tree.0.join("root")));
    assert_eq!(reply["items"].as_array().unwrap().len(), 2000);
    assert_eq!(reply["truncated"], true);
    assert_eq!(reply["installed"], false);
    let ids: std::collections::HashSet<&str> =
        reply["items"].as_array().unwrap().iter().map(|i| i["id"].as_str().unwrap()).collect();
    assert!(ids.contains("2000") && !ids.contains("2001"), "the first 2000 in id order are kept");
    assert_eq!(reply["items"][0]["reason"], "noProject");
}
