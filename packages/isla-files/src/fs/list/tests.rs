//! Tests for browsing: permission strings, listing, completion, `du`, `stat`.

use super::*;

#[test]
fn modes() {
    assert_eq!(mode_string(0o755), "rwxr-xr-x");
    assert_eq!(mode_string(0o644), "rw-r--r--");
    assert_eq!(mode_string(0o4755), "rwsr-xr-x");
    assert_eq!(mode_string(0o1777), "rwxrwxrwt");
    assert_eq!(mode_string(0o2640), "rw-r-S---");
}

#[test]
fn modes_ignore_type_and_cover_every_bit() {
    let cases = [
        (0o000, "---------"),
        (0o777, "rwxrwxrwx"),
        (0o100644, "rw-r--r--"),
        (0o040755, "rwxr-xr-x"),
        (0o120777, "rwxrwxrwx"),
        (0o020620, "rw--w----"),
        (0o400, "r--------"),
        (0o200, "-w-------"),
        (0o100, "--x------"),
        (0o040, "---r-----"),
        (0o020, "----w----"),
        (0o010, "-----x---"),
        (0o004, "------r--"),
        (0o002, "-------w-"),
        (0o001, "--------x"),
        (0o4000, "--S------"),
        (0o4100, "--s------"),
        (0o2000, "-----S---"),
        (0o2010, "-----s---"),
        (0o1000, "--------T"),
        (0o1001, "--------t"),
        (0o7000, "--S--S--T"),
        (0o7777, "rwsrwsrwt"),
        (0o106754, "rwsr-sr--"),
    ];
    for (mode, expected) in cases {
        assert_eq!(mode_string(mode), expected, "{mode:o}");
    }
}

#[test]
fn listing_and_completion() {
    let dir = tempfile::tempdir().unwrap();
    let d = dir.path();
    std::fs::create_dir(d.join("Docs")).unwrap();
    std::fs::create_dir(d.join("downloads")).unwrap();
    std::fs::write(d.join("dog.txt"), "woof").unwrap();
    std::fs::write(d.join(".dotfile"), "").unwrap();
    std::fs::write(d.join("other"), "").unwrap();

    let listed = list(d.to_str().unwrap(), false).unwrap();
    assert_eq!(listed["entries"].as_array().unwrap().len(), 4);
    assert_eq!(listed["writable"], true);
    let listed = list(d.to_str().unwrap(), true).unwrap();
    assert_eq!(listed["entries"].as_array().unwrap().len(), 5);
    assert!(list(d.join("nope").to_str().unwrap(), false).unwrap_err().to_string().contains("No such file"));

    let done = complete(&format!("{}/do", d.display())).unwrap();
    let names: Vec<&str> =
        done["matches"].as_array().unwrap().iter().map(|m| m["name"].as_str().unwrap()).collect();
    assert_eq!(names, vec!["Docs", "downloads", "dog.txt"]);
    assert_eq!(done["dir"], d.to_str().unwrap());
    let done = complete(&format!("{}/.", d.display())).unwrap();
    assert_eq!(done["matches"][0]["name"], ".dotfile");

    let usage = du(d).unwrap();
    assert_eq!(usage["files"], 3);
    assert_eq!(usage["dirs"], 2);
    assert_eq!(usage["size"], 4);

    let info = stat(&d.join("dog.txt")).unwrap();
    assert_eq!(info["mode"].as_str().unwrap().len(), 9);
    assert!(!info["owner"].as_str().unwrap().is_empty());
    assert_eq!(info["target"], "");
}
