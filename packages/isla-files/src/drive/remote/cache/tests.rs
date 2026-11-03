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

#[test]
fn keeps_the_folders_used_last() {
    let temp = tempfile::tempdir().unwrap();
    let mut store = Store::new(temp.path().to_owned(), 3);
    for name in ["a", "b", "c"] {
        store.put(&path(&format!("drive:g/{name}")), Vec::new(), 1, 0);
    }
    store.get(&path("drive:g/a"));
    store.put(&path("drive:g/d"), Vec::new(), 1, 0);
    let kept: Vec<bool> =
        ["a", "b", "c", "d"].iter().map(|n| store.fresh(&path(&format!("drive:g/{n}")), 0)).collect();
    assert_eq!(kept, [true, false, true, true]);
}

#[test]
fn keeps_listings_across_restarts() {
    let temp = tempfile::tempdir().unwrap();
    let files = temp.path().join("cache");
    let (hooks, calls) = fake_rclone(temp.path(), FILES);
    let cache = Arc::new(Cache::new(files.clone(), LONG, hooks));
    let dir = path("drive:g/Docs");
    let items = cache.list(&dir).unwrap().items;
    cache.flush();
    let file = Store::file(&files, "g");
    assert_eq!(std::fs::metadata(&file).unwrap().permissions().mode() & 0o777, 0o600);
    let (hooks, _) = fake_rclone(temp.path(), FILES);
    let again = Arc::new(Cache::new(files.clone(), LONG, hooks));
    let listed = again.list(&dir).unwrap();
    assert!(listed.cached.is_some());
    assert_eq!((listed.items, count(&calls)), (items, 1));
    // An account that is gone loses its file.
    again.keep_accounts(&["other".to_owned()]);
    assert!(!file.exists());
}

#[test]
fn drops_written_folders_and_parents() {
    let temp = tempfile::tempdir().unwrap();
    let mut store = Store::new(temp.path().to_owned(), 100);
    let folders = ["", "a", "a/b", "a/b/c", "a/x", "z", "Backup", "Backup/d/x", "Backup/Older versions/1"];
    folders.iter().for_each(|f| _ = store.put(&DrivePath::new("g", f), Vec::new(), 100, 0));
    let has = |store: &mut Store, f: &str| store.fresh(&DrivePath::new("g", f), 0);
    store.drop_copies(mkdir_drop(&path("drive:g/a/x")));
    assert!(!has(&mut store, "a/x") && !has(&mut store, "a") && has(&mut store, "a/b"));
    store.drop_copies(copy_drop(&path("drive:g/z"), &[path("drive:g/a/b")]));
    assert!(!has(&mut store, "z") && !has(&mut store, "") && !has(&mut store, "a/b/c"));
    store.put(&DrivePath::new("g", "Backup/d"), Vec::new(), 300, 0);
    let backup = super::super::super::config::Backup {
        remote: "g".into(),
        dest: "Backup/d".into(),
        ..Default::default()
    };
    store.drop_copies(backup_drop(&backup, 200));
    let left: Vec<bool> = ["Backup", "Backup/d", "Backup/d/x", "Backup/Older versions/1"]
        .iter()
        .map(|f| has(&mut store, f))
        .collect();
    assert_eq!(left, [false, true, false, false]);
    // A read that started before a drop of its folder is not kept.
    let seen = store.dropped();
    store.drop_copies(mkdir_drop(&path("drive:g/q")));
    assert!(store.put(&DrivePath::new("g", "q"), Vec::new(), now(), seen).is_none());
    assert!(store.put(&DrivePath::new("g", "r/s"), Vec::new(), now(), seen).is_some());
}

#[test]
fn prefetches_two_at_a_time() {
    let temp = tempfile::tempdir().unwrap();
    let (running, most, calls) =
        (Arc::new(AtomicUsize::new(0)), Arc::new(AtomicUsize::new(0)), Arc::new(AtomicUsize::new(0)));
    let (r, m, c) = (Arc::clone(&running), Arc::clone(&most), Arc::clone(&calls));
    let cache = Arc::new(Cache::new(
        temp.path().to_owned(),
        LONG,
        hooks(move |dir| {
            c.fetch_add(1, Ordering::SeqCst);
            m.fetch_max(r.fetch_add(1, Ordering::SeqCst) + 1, Ordering::SeqCst);
            std::thread::sleep(Duration::from_millis(50));
            r.fetch_sub(1, Ordering::SeqCst);
            Ok(if dir.path.is_empty() {
                (0..6).map(|n| item(&format!("f{n}"), true, 1)).collect()
            } else {
                Vec::new()
            })
        }),
    ));
    cache.list(&path("drive:g")).unwrap();
    let start = Instant::now();
    while calls.load(Ordering::SeqCst) < 7 && start.elapsed() < LONG {
        std::thread::sleep(Duration::from_millis(5));
    }
    settle(&cache);
    assert_eq!((calls.load(Ordering::SeqCst), most.load(Ordering::SeqCst)), (7, 2));
    // Opening a prefetched folder is instant.
    assert!(cache.list(&path("drive:g/f3")).unwrap().cached.is_some());
}
