//! Tests for the copy, move and delete jobs: conflict policies, `resolve`
//! from another thread, cancel, what a copy preserves, and a packed
//! backup's `latest` link restored as its folder.

use std::fs::File;
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::time::{Duration, SystemTime};

use anyhow::Result;
use serde_json::Value;

use super::runner::{Outcome, run};
use super::{Policy, Run, Sink, cancel, delete_paths, register, resolve, transfer, transfer_in};

fn quiet() -> Sink {
    Arc::new(|_| {})
}

fn sync(policy: Policy, work: impl FnOnce(&mut Run) -> Result<()>) -> Outcome {
    run(register(), "copy", policy, quiet(), work)
}

fn tree(root: &Path) {
    std::fs::create_dir_all(root.join("src/sub")).unwrap();
    std::fs::write(root.join("src/a.txt"), "aaa").unwrap();
    std::fs::write(root.join("src/sub/b.txt"), "bb").unwrap();
    std::os::unix::fs::symlink("a.txt", root.join("src/link")).unwrap();
    std::fs::create_dir(root.join("dest")).unwrap();
}

#[test]
fn copy_preserves_tree_links_modes_and_times() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    std::fs::set_permissions(r.join("src/a.txt"), std::fs::Permissions::from_mode(0o640)).unwrap();
    let old = SystemTime::UNIX_EPOCH + Duration::from_secs(1_000_000);
    File::options().write(true).open(r.join("src/a.txt")).unwrap().set_modified(old).unwrap();
    let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src")], &r.join("dest"), false));
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(out.results, vec![r.join("dest/src").to_string_lossy()]);
    assert_eq!(std::fs::read_to_string(r.join("dest/src/sub/b.txt")).unwrap(), "bb");
    assert_eq!(std::fs::read_link(r.join("dest/src/link")).unwrap(), PathBuf::from("a.txt"));
    let meta = std::fs::metadata(r.join("dest/src/a.txt")).unwrap();
    assert_eq!(meta.mode() & 0o777, 0o640);
    assert_eq!(meta.modified().unwrap(), old);
    assert!(r.join("src/a.txt").exists());
}

#[test]
fn copy_conflict_policies() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    std::fs::write(r.join("dest/a.txt"), "old").unwrap();
    let src = [r.join("src/a.txt")];

    let out = sync(Policy::Skip, |run| transfer(run, &src, &r.join("dest"), false));
    assert_eq!(out.state, "done");
    assert!(out.results.is_empty());
    assert_eq!(std::fs::read_to_string(r.join("dest/a.txt")).unwrap(), "old");

    let out = sync(Policy::Rename, |run| transfer(run, &src, &r.join("dest"), false));
    assert_eq!(out.results, vec![r.join("dest/a (2).txt").to_string_lossy()]);
    assert_eq!(std::fs::read_to_string(r.join("dest/a (2).txt")).unwrap(), "aaa");

    let out = sync(Policy::Replace, |run| transfer(run, &src, &r.join("dest"), false));
    assert_eq!(out.state, "done");
    assert_eq!(std::fs::read_to_string(r.join("dest/a.txt")).unwrap(), "aaa");
}

#[test]
fn ask_waits_for_resolve() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    std::fs::write(r.join("dest/a.txt"), "old").unwrap();
    let job = register();
    let id = job.id;
    let events = Arc::new(Mutex::new(Vec::new()));
    let seen = events.clone();
    let sink: Sink = Arc::new(move |fields: Value| {
        if fields["state"] == "conflict" {
            assert_eq!(fields["target"]["name"], "a.txt");
            // Answer from another thread, like the island would.
            std::thread::spawn(move || resolve(id, "rename", true).unwrap());
        }
        seen.lock().unwrap().push(fields["state"].as_str().unwrap().to_owned());
    });
    let src = [r.join("src/a.txt")];
    let out = run(job, "copy", Policy::Ask, sink, |run| transfer(run, &src, &r.join("dest"), false));
    assert_eq!(out.state, "done");
    assert_eq!(out.results, vec![r.join("dest/a (2).txt").to_string_lossy()]);
    let events = events.lock().unwrap();
    assert!(events.contains(&"conflict".to_owned()));
    assert_eq!(events.last().unwrap(), "done");
}

mod conflicts;
