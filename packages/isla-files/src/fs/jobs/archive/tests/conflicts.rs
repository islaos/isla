//! Conflicts and cancellation: skip, rename, replace and ask for both jobs,
//! and no staging or temp file left behind.

use std::sync::{Arc, Mutex};

use serde_json::Value;

use super::{
    Format, Policy, assert_same, compress, extract, mkdir, pack, quiet, staging_left, sync, tree, unpack_to,
};
use crate::fs::jobs::{Sink, cancel, register, resolve, run as run_job};
use crate::fs::sys;

#[test]
fn extract_conflicts() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let src = tree(r);
    let archive = pack(&[src], r, Some("pack"), Format::Zip);
    let x = mkdir(r.join("x"));
    assert_eq!(unpack_to(&archive, &x, false, Policy::Ask).state, "done");
    std::fs::write(x.join("src/a.txt"), "changed").unwrap();
    std::fs::write(x.join("src/mine.txt"), "mine").unwrap();

    let out = unpack_to(&archive, &x, false, Policy::Skip);
    assert_eq!(out.state, "done", "{}", out.error);
    assert!(out.results.is_empty());
    assert_eq!(std::fs::read_to_string(x.join("src/a.txt")).unwrap(), "changed");

    let out = unpack_to(&archive, &x, false, Policy::Rename);
    assert_eq!(out.results, vec![x.join("src (2)").to_string_lossy()]);
    assert_eq!(std::fs::read_to_string(x.join("src (2)/a.txt")).unwrap(), "aaa");

    // Replace merges folders: archived files win, others stay.
    let out = unpack_to(&archive, &x, false, Policy::Replace);
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(std::fs::read_to_string(x.join("src/a.txt")).unwrap(), "aaa");
    assert!(x.join("src/mine.txt").exists());
    assert!(staging_left(&x).is_empty());
}

#[test]
fn extract_ask_waits_for_resolve() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let src = tree(r);
    let archive = pack(&[src], r, Some("pack"), Format::TarGz);
    let x = mkdir(r.join("x"));
    assert_eq!(unpack_to(&archive, &x, false, Policy::Ask).state, "done");
    let job = register();
    let id = job.id;
    let states = Arc::new(Mutex::new(Vec::new()));
    let seen = states.clone();
    let sink: Sink = Arc::new(move |fields: Value| {
        if fields["state"] == "conflict" {
            assert_eq!(fields["kind"], "extract");
            assert_eq!(fields["target"]["name"], "src");
            std::thread::spawn(move || resolve(id, "rename", false).unwrap());
        }
        sys::lock(&seen).push(fields["state"].as_str().unwrap().to_owned());
    });
    let out = run_job(job, "extract", Policy::Ask, sink, |run| extract(run, &[archive], Some(&x), false));
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(out.results, vec![x.join("src (2)").to_string_lossy()]);
    assert!(sys::lock(&states).contains(&"conflict".to_owned()));
}

#[test]
fn cancel_at_conflict_cleans_staging() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let src = tree(r);
    let archive = pack(&[src], r, Some("pack"), Format::Zip);
    let x = mkdir(r.join("x"));
    assert_eq!(unpack_to(&archive, &x, false, Policy::Ask).state, "done");
    let job = register();
    let id = job.id;
    let sink: Sink = Arc::new(move |fields: Value| {
        if fields["state"] == "conflict" {
            // The staging folder holds the whole tree right now.
            cancel(id).unwrap();
        }
    });
    let out = run_job(job, "extract", Policy::Ask, sink, |run| extract(run, &[archive], Some(&x), false));
    assert_eq!(out.state, "cancelled");
    assert!(staging_left(&x).is_empty());
    assert!(!x.join("src (2)").exists());

    // Cancelled before it starts: nothing at all.
    let job = register();
    cancel(job.id).unwrap();
    let archive = r.join("pack.zip");
    let y = mkdir(r.join("y"));
    let out = run_job(job, "extract", Policy::Ask, quiet(), |run| extract(run, &[archive], Some(&y), false));
    assert_eq!(out.state, "cancelled");
    assert_eq!(std::fs::read_dir(&y).unwrap().count(), 0);
}

#[test]
fn compress_conflicts() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let src = tree(r);
    std::fs::write(r.join("pack.zip"), "old").unwrap();
    let paths = [src];
    let go = |policy| sync("compress", policy, |run| compress(run, &paths, r, Some("pack"), Format::Zip));

    let out = go(Policy::Skip);
    assert_eq!(out.state, "done", "{}", out.error);
    assert!(out.results.is_empty());
    assert_eq!(std::fs::read_to_string(r.join("pack.zip")).unwrap(), "old");

    let out = go(Policy::Rename);
    assert_eq!(out.results, vec![r.join("pack (2).zip").to_string_lossy()]);

    let out = go(Policy::Replace);
    assert_eq!(out.results, vec![r.join("pack.zip").to_string_lossy()]);
    let x = mkdir(r.join("x"));
    assert_eq!(unpack_to(&r.join("pack.zip"), &x, false, Policy::Ask).state, "done");
    assert_same(&r.join("src"), &x.join("src"));

    // Ask, then cancel at the question: the temp file goes.
    let job = register();
    let id = job.id;
    let sink: Sink = Arc::new(move |fields: Value| {
        if fields["state"] == "conflict" {
            assert_eq!(fields["kind"], "compress");
            cancel(id).unwrap();
        }
    });
    let out = run_job(job, "compress", Policy::Ask, sink, |run| {
        compress(run, &paths, r, Some("pack"), Format::Zip)
    });
    assert_eq!(out.state, "cancelled");
    assert!(staging_left(r).is_empty());
}
