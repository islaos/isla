//! The library against real trees in a temp dir: every malicious item the
//! contract lists, the skipped names, the states, the item cap.

use std::ffi::CString;
use std::os::unix::fs::symlink;
use std::path::{Path, PathBuf};

use serde_json::Value;

use super::list;

/// A fresh temp dir, removed on drop.
struct Tree(PathBuf);

impl Tree {
    fn new(name: &str) -> Tree {
        let dir = std::env::temp_dir().join(format!("isla-workshop-{}-{name}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        Tree(dir)
    }

    fn write(&self, path: &str, bytes: &[u8]) -> PathBuf {
        let path = self.0.join(path);
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        std::fs::write(&path, bytes).unwrap();
        path
    }
}

impl Drop for Tree {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

fn fifo(path: &Path) {
    std::fs::create_dir_all(path.parent().unwrap()).unwrap();
    let name = CString::new(path.to_str().unwrap()).unwrap();
    // SAFETY: a valid C string.
    assert_eq!(unsafe { libc::mkfifo(name.as_ptr(), 0o600) }, 0);
}

const C: &str = "lib/steamapps/workshop/content/431960";

fn video(file: &str) -> String {
    format!(r#"{{"type":"Video","file":"{file}","title":"T","tags":["Nature"],"contentrating":"Everyone"}}"#)
}

/// The fixture: a WE library with one item per case, and an unmounted one.
fn fixture(tree: &Tree) {
    let vdf = format!(
        "\"libraryfolders\" {{ \"0\" {{ \"path\" \"{0}/lib\" \"apps\" {{ \"431960\" \"1\" }} }}\n\
         \"1\" {{ \"path\" \"{0}/gone\" \"apps\" {{ \"730\" \"1\" }} }} }}",
        tree.0.display()
    );
    tree.write("root/steamapps/libraryfolders.vdf", vdf.as_bytes());
    let title = r#"{"type":"video","file":"rain.mp4","title":"Rain\u202Ey\u0007 window"}"#;
    tree.write(&format!("{C}/1/project.json"), title.as_bytes());
    tree.write(&format!("{C}/1/rain.mp4"), b"mp4");
    tree.write(&format!("{C}/2/project.json"), video("sub/clip.mp4").as_bytes());
    tree.write(&format!("{C}/2/sub/clip.mp4"), b"mp4");
    for (id, kind) in [("3", "scene"), ("4", "Web"), ("5", "application"), ("6", "preset")] {
        tree.write(&format!("{C}/{id}/project.json"), format!(r#"{{"type":"{kind}"}}"#).as_bytes());
    }
    tree.write(&format!("{C}/7/project.json"), video("../1/rain.mp4").as_bytes());
    tree.write(&format!("{C}/8/project.json"), video("/etc/passwd.mp4").as_bytes());
    tree.write(&format!("{C}/9/project.json"), video("out.mp4").as_bytes());
    let outside = tree.write("outside/secret.mp4", b"mp4");
    symlink(&outside, tree.0.join(format!("{C}/9/out.mp4"))).unwrap();
    symlink(tree.0.join(format!("{C}/1")), tree.0.join(format!("{C}/10"))).unwrap();
    let project = tree.write("outside/project.json", video("rain.mp4").as_bytes());
    tree.write(&format!("{C}/11/rain.mp4"), b"mp4");
    symlink(&project, tree.0.join(format!("{C}/11/project.json"))).unwrap();
    let big = format!(r#"{{"type":"video","file":"a.mp4","title":"{}"}}"#, "x".repeat(100 * 1024));
    tree.write(&format!("{C}/12/project.json"), big.as_bytes());
    tree.write(&format!("{C}/13/project.json"), b"{\"type\":\"video\",");
    tree.write(&format!("{C}/14/rain.mp4"), b"mp4");
    tree.write(&format!("{C}/15/project.json"), video("gone.mp4").as_bytes());
    tree.write(&format!("{C}/16/project.json"), video("huge.mp4").as_bytes());
    let huge = std::fs::File::create(tree.0.join(format!("{C}/16/huge.mp4"))).unwrap();
    huge.set_len(1100 * 1024 * 1024).unwrap();
    tree.write(&format!("{C}/17/project.json"), video("run.exe").as_bytes());
    tree.write(&format!("{C}/17/run.exe"), b"MZ");
    fifo(&tree.0.join(format!("{C}/18/project.json")));
    tree.write(&format!("{C}/19/project.json"), video("clip.mp4").as_bytes());
    fifo(&tree.0.join(format!("{C}/19/clip.mp4")));
    tree.write(&format!("{C}/20/project.json"), video("lnk/clip.mp4").as_bytes());
    tree.write(&format!("{C}/20/sub/clip.mp4"), b"mp4");
    symlink("sub", tree.0.join(format!("{C}/20/lnk"))).unwrap();
    tree.write(&format!("{C}/21/project.json"), br#"{"type":"video","file":7}"#);
    tree.write(&format!("{C}/22/project.json"), video("sub.mp4").as_bytes());
    std::fs::create_dir_all(tree.0.join(format!("{C}/22/sub.mp4"))).unwrap();
    std::fs::create_dir_all(tree.0.join(format!("{C}/notanid"))).unwrap();
    std::fs::create_dir_all(tree.0.join(format!("{C}/123456789012345678901"))).unwrap();
    tree.write(&format!("{C}/23"), b"a plain file");
}

/// (id, reason) in id order, whatever order the reply sorted them in.
fn reasons(reply: &Value) -> Vec<(String, String)> {
    let items = reply["items"].as_array().unwrap();
    let mut out: Vec<(String, String)> = items
        .iter()
        .map(|i| (i["id"].as_str().unwrap().into(), i["reason"].as_str().unwrap().into()))
        .collect();
    out.sort_by_key(|(id, _)| id.parse::<u64>().unwrap());
    out
}

fn by_id<'a>(reply: &'a Value, id: &str) -> &'a Value {
    reply["items"].as_array().unwrap().iter().find(|i| i["id"] == id).unwrap()
}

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
    let huge = format!("\"libraryfolders\" {{ \"a\" \"{}\" }}", "x".repeat(super::vdf::MAX_SIZE));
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
    let got = super::targets::targets(&tree.0.join("root"), &|| false);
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
    assert_eq!(super::targets::states(&tree.0.join("root")), got.states, "the mount check reads the same");
    let stopped = super::targets::targets(&tree.0.join("root"), &|| true);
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
