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

#[test]
fn copy_into_same_dir_keeps_both() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    let out = sync(Policy::Ask, |run| {
        transfer(run, &[r.join("src/a.txt"), r.join("src/sub")], &r.join("src"), false)
    });
    assert_eq!(out.state, "done", "{}", out.error);
    assert!(r.join("src/a (2).txt").exists());
    assert!(r.join("src/sub (2)/b.txt").exists());
}

#[test]
fn copy_into_itself_fails() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src")], &r.join("src/sub"), false));
    assert_eq!(out.state, "failed");
    assert!(out.error.contains("into itself"), "{}", out.error);
    let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src")], &r.join("src"), true));
    assert_eq!(out.state, "failed");
}

#[test]
fn move_across_dirs_and_onto_itself() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src/sub")], &r.join("dest"), true));
    assert_eq!(out.state, "done", "{}", out.error);
    assert!(!r.join("src/sub").exists());
    assert_eq!(std::fs::read_to_string(r.join("dest/sub/b.txt")).unwrap(), "bb");

    // Same place: a no-op, not a conflict.
    let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src/a.txt")], &r.join("src"), true));
    assert_eq!(out.state, "done");
    assert!(out.results.is_empty());
    assert!(r.join("src/a.txt").exists());
}

#[test]
fn move_replace_merges_folders() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    std::fs::create_dir(r.join("dest/sub")).unwrap();
    std::fs::write(r.join("dest/sub/keep.txt"), "k").unwrap();
    std::fs::write(r.join("dest/sub/b.txt"), "old").unwrap();
    let out = sync(Policy::Replace, |run| transfer(run, &[r.join("src/sub")], &r.join("dest"), true));
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(std::fs::read_to_string(r.join("dest/sub/b.txt")).unwrap(), "bb");
    assert!(r.join("dest/sub/keep.txt").exists());
    assert!(!r.join("src/sub").exists());
}

#[test]
fn cancel_before_start() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    let job = register();
    cancel(job.id).unwrap();
    let out =
        run(job, "copy", Policy::Ask, quiet(), |run| transfer(run, &[r.join("src")], &r.join("dest"), false));
    assert_eq!(out.state, "cancelled");
    assert!(!r.join("dest/src").exists());
}

#[test]
fn delete_counts_files() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    tree(r);
    let out = sync(Policy::Ask, |run| delete_paths(run, &[r.join("src")]));
    assert_eq!(out.state, "done");
    assert!(!r.join("src").exists());
}

#[test]
fn copies_a_packed_latest_link_as_its_folder() {
    let root = tempfile::tempdir().unwrap();
    let r = std::fs::canonicalize(root.path()).unwrap();
    // A mount as `restic mount` lays it out, under `packed`.
    let packed = r.join("packed");
    let versions = packed.join("gdrive-pessoal/tags/isla-k3f9");
    let version = versions.join("2026-11-03T14:05:22+01:00");
    std::fs::create_dir_all(version.join("home/u/Videos")).unwrap();
    std::fs::write(version.join("home/u/Videos/cut.txt"), "the cut").unwrap();
    std::os::unix::fs::symlink("cut.txt", version.join("home/u/Videos/link")).unwrap();
    std::os::unix::fs::symlink("2026-11-03T14:05:22+01:00", versions.join("latest")).unwrap();
    std::fs::create_dir(r.join("dest")).unwrap();
    let out = sync(Policy::Ask, |run| {
        transfer_in(run, &[versions.join("latest")], &r.join("dest"), false, &packed)
    });
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(out.results, vec![r.join("dest/latest").to_string_lossy()]);
    let copied = r.join("dest/latest");
    assert!(std::fs::symlink_metadata(&copied).unwrap().is_dir());
    assert_eq!(std::fs::read_to_string(copied.join("home/u/Videos/cut.txt")).unwrap(), "the cut");
    // The backed up files' own links stay links.
    assert_eq!(std::fs::read_link(copied.join("home/u/Videos/link")).unwrap(), PathBuf::from("cut.txt"));
    // Outside the mounts a link stays a link.
    std::os::unix::fs::symlink("dest", r.join("elsewhere")).unwrap();
    std::fs::create_dir(r.join("other")).unwrap();
    let out =
        sync(Policy::Ask, |run| transfer_in(run, &[r.join("elsewhere")], &r.join("other"), false, &packed));
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(std::fs::read_link(r.join("other/elsewhere")).unwrap(), PathBuf::from("dest"));
}
