//! Tests of the listing cache: answers from the copy, refreshes that
//! report only changes, the LRU cap, the file, drops and the prefetch cap.

use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use super::super::super::path::DrivePath;
use super::super::super::rclone::Failure;
use super::super::list::{Item, parse};
use super::drops::{copy_drop, mkdir_drop};
use super::store::Store;
use super::{Cache, Hooks, backup_drop, now};
use crate::fs::sys::lock;

const LONG: Duration = Duration::from_secs(60);

pub(super) fn item(name: &str, dir: bool, mtime: i64) -> Item {
    Item { name: name.into(), dir, size: if dir { 0 } else { 10 }, mtime, mime: "text/plain".into() }
}

pub(super) fn path(text: &str) -> DrivePath {
    DrivePath::parse(text).unwrap()
}

pub(super) fn hooks(
    read: impl Fn(&DrivePath) -> Result<Vec<Item>, Failure> + Send + Sync + 'static,
) -> Hooks {
    Hooks { read: Box::new(read), changed: Box::new(|_| {}), ended: Box::new(|_| Vec::new()) }
}

/// A fake rclone (as `ISLA_RCLONE` would name it) that notes each call
/// in `calls` and answers `lsjson` with `answer`; and a reader running it.
fn fake_rclone(dir: &Path, answer: &str) -> (Hooks, PathBuf) {
    let (script, calls) = (dir.join("rclone"), dir.join("calls"));
    let body = format!("#!/bin/sh\necho \"$@\" >> '{}'\ncat <<'EOF'\n{answer}\nEOF\n", calls.display());
    std::fs::write(&script, body).unwrap();
    std::fs::set_permissions(&script, std::fs::Permissions::from_mode(0o755)).unwrap();
    let read = move |dir: &DrivePath| {
        let out = std::process::Command::new("sh").arg(&script).args(["lsjson", &dir.target()]).output();
        parse(&String::from_utf8_lossy(&out.map_err(|e| Failure::Error(e.to_string()))?.stdout))
    };
    (hooks(read), calls)
}

fn count(calls: &Path) -> usize {
    std::fs::read_to_string(calls).map_or(0, |text| text.lines().count())
}

/// Waits for the background reads to end.
pub(super) fn settle(cache: &Cache) {
    let start = Instant::now();
    while (!lock(&cache.busy).is_empty() || !lock(&cache.pool.queue).is_empty()) && start.elapsed() < LONG {
        std::thread::sleep(Duration::from_millis(5));
    }
    std::thread::sleep(Duration::from_millis(20));
}

const FILES: &str =
    r#"[{"Name":"a.txt","Size":3,"MimeType":"text/plain","ModTime":"2026-10-30T12:00:00Z","IsDir":false}]"#;

#[test]
fn answers_from_the_copy_without_rclone() {
    let temp = tempfile::tempdir().unwrap();
    let (hooks, calls) = fake_rclone(temp.path(), FILES);
    let cache = Arc::new(Cache::new(temp.path().join("cache"), LONG, hooks));
    let dir = path("drive:g/Docs");
    let first = cache.list(&dir).unwrap();
    assert_eq!((first.cached, first.items.len(), count(&calls)), (None, 1, 1));
    let second = cache.list(&dir).unwrap();
    assert!(second.cached.is_some_and(|read| read <= now()));
    assert_eq!((second.items, count(&calls)), (first.items, 1));
}

#[test]
fn refresh_reports_only_differences() {
    let temp = tempfile::tempdir().unwrap();
    let answer = Arc::new(Mutex::new(Ok(vec![item("a", false, 1)])));
    let changed = Arc::new(Mutex::new(Vec::new()));
    let (reads, seen) = (Arc::clone(&answer), Arc::clone(&changed));
    let mut hooks = hooks(move |_| lock(&reads).clone());
    hooks.changed = Box::new(move |path| lock(&seen).push(path.to_owned()));
    let cache = Arc::new(Cache::new(temp.path().to_owned(), LONG, hooks));
    let dir = path("drive:g/Docs");
    let age = |items: Vec<Item>| {
        let seen = cache.store("g").dropped();
        cache.store("g").put(&dir, items, now() - 60, seen);
    };
    age(vec![item("a", false, 1)]);
    assert!(cache.list(&dir).unwrap().cached.is_some_and(|read| read <= now() - 60));
    settle(&cache);
    assert!(lock(&changed).is_empty());
    age(vec![item("a", false, 1)]);
    *lock(&answer) = Ok(vec![item("a", false, 2)]);
    cache.list(&dir).unwrap();
    settle(&cache);
    assert_eq!(*lock(&changed), vec!["drive:g/Docs".to_owned()]);
    // A failed read keeps the copy and says nothing.
    age(vec![item("a", false, 1)]);
    *lock(&answer) = Err(Failure::Offline);
    cache.list(&dir).unwrap();
    settle(&cache);
    assert_eq!(lock(&changed).len(), 1);
    assert_eq!(cache.store("g").get(&dir).unwrap().items, vec![item("a", false, 1)]);
}

mod keeping;
