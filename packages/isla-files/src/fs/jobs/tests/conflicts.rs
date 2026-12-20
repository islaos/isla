// Tests of same-folder copies, moves, cancel, deletes and packed links.

use super::*;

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
