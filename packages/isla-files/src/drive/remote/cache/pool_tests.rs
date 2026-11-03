//! Tests of the background reads: refreshes run two at a time and once
//! per folder, ahead of reading ahead, and a folder the user left does
//! not replace the subfolders read ahead.

use std::path::Path;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use super::super::super::path::DrivePath;
use super::super::list::Item;
use super::tests::{hooks, item, path, settle};
use super::{Cache, now};
use crate::fs::sys::lock;

const LONG: Duration = Duration::from_secs(60);

/// The folders read, in order, and the most reads at once.
#[derive(Default)]
struct Reads {
    order: Mutex<Vec<String>>,
    running: AtomicUsize,
    most: AtomicUsize,
}

impl Reads {
    fn order(&self) -> Vec<String> {
        lock(&self.order).clone()
    }
}

/// A cache in `files` whose reads take `took(dir)` and answer `answer(dir)`, noted in
/// the returned `Reads`; its `dirChanged` folders go to the returned list.
fn cache(
    files: &Path,
    took: impl Fn(&DrivePath) -> u64 + Send + Sync + 'static,
    answer: impl Fn(&DrivePath) -> Vec<Item> + Send + Sync + 'static,
) -> (Arc<Cache>, Arc<Reads>, Arc<Mutex<Vec<String>>>) {
    let (reads, changed) = (Arc::new(Reads::default()), Arc::new(Mutex::new(Vec::new())));
    let (noted, seen) = (Arc::clone(&reads), Arc::clone(&changed));
    let mut hooks = hooks(move |dir| {
        lock(&noted.order).push(dir.path.clone());
        noted.most.fetch_max(noted.running.fetch_add(1, Ordering::SeqCst) + 1, Ordering::SeqCst);
        std::thread::sleep(Duration::from_millis(took(dir)));
        noted.running.fetch_sub(1, Ordering::SeqCst);
        Ok(answer(dir))
    });
    hooks.changed = Box::new(move |dir| lock(&seen).push(dir.to_owned()));
    (Arc::new(Cache::new(files.to_owned(), LONG, hooks)), reads, changed)
}

/// Keeps a copy of `dir`, read a minute ago, so `list` answers it and
/// reads it again.
fn aged(cache: &Cache, dir: &str, items: Vec<Item>) {
    let seen = cache.store("g").dropped();
    cache.store("g").put(&path(dir), items, now() - 60, seen);
}

#[test]
fn refreshes_run_two_at_a_time_once_per_folder() {
    let temp = tempfile::tempdir().unwrap();
    let (cache, reads, changed) = cache(temp.path(), |_| 50, |_| vec![item("new", false, 2)]);
    let folders: Vec<String> = (0..6).map(|n| format!("drive:g/d{n}")).collect();
    folders.iter().for_each(|dir| aged(&cache, dir, vec![item("old", false, 1)]));
    for dir in &folders {
        assert!(cache.list(&path(dir)).unwrap().cached.is_some());
    }
    // Listed again while waiting, being read or just read: no new read.
    for _ in 0..3 {
        cache.list(&path("drive:g/d0")).unwrap();
        std::thread::sleep(Duration::from_millis(30));
    }
    settle(&cache);
    let mut order = reads.order();
    order.sort();
    assert_eq!(order, ["d0", "d1", "d2", "d3", "d4", "d5"]);
    assert_eq!(reads.most.load(Ordering::SeqCst), 2);
    assert_eq!(lock(&changed).len(), 6);
}

#[test]
fn a_refresh_goes_before_reading_ahead() {
    let subfolders = |dir: &DrivePath| -> Vec<Item> {
        if dir.path.is_empty() {
            (0..6).map(|n| item(&format!("f{n}"), true, 1)).collect()
        } else {
            Vec::new()
        }
    };
    let temp = tempfile::tempdir().unwrap();
    let (cache, reads, _) = cache(temp.path(), |_| 50, subfolders);
    aged(&cache, "drive:g/x", Vec::new());
    cache.list(&path("drive:g")).unwrap();
    cache.list(&path("drive:g/x")).unwrap();
    settle(&cache);
    // The root, then at most the two reads ahead already running, then
    // the refresh (whose empty listing then replaces the rest).
    let order = reads.order();
    let refresh = order.iter().position(|dir| dir == "x");
    assert!(refresh.is_some_and(|at| at <= 3), "{order:?}");
}

#[test]
fn a_folder_left_does_not_replace_the_read_ahead() {
    // `a` answers slowly with subfolders; by then the user is in `b`.
    let took = |dir: &DrivePath| if dir.path == "a" { 300 } else { 10 };
    let answer = |dir: &DrivePath| match dir.path.as_str() {
        "a" => vec![item("a1", true, 1), item("a2", true, 1)],
        "b" => vec![item("b1", true, 1)],
        _ => Vec::new(),
    };
    let temp = tempfile::tempdir().unwrap();
    let (cache, reads, _) = cache(temp.path(), took, answer);
    aged(&cache, "drive:g/a", Vec::new());
    cache.list(&path("drive:g/a")).unwrap();
    std::thread::sleep(Duration::from_millis(50));
    cache.list(&path("drive:g/b")).unwrap();
    settle(&cache);
    let order = reads.order();
    assert!(order.contains(&"b/b1".to_owned()), "{order:?}");
    assert!(!order.iter().any(|dir| dir.starts_with("a/")), "{order:?}");
}
