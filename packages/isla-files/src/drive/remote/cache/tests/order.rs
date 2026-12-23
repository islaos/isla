//! The order of the background reads: a refresh goes ahead of reading ahead.

use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::Duration;

use super::super::super::super::path::DrivePath;
use super::super::super::list::Item;
use super::super::tests::{item, path, settle};
use super::{aged, cache};

/// Waits for `flag`, however slow the machine is.
fn wait(flag: &AtomicBool) {
    while !flag.load(Ordering::SeqCst) {
        std::thread::sleep(Duration::from_millis(1));
    }
}

#[test]
fn a_refresh_goes_before_reading_ahead() {
    // Reading ahead stays held until `x` waits; then only `f0` ends, so
    // the one free worker shows what comes next.
    let (listed, refreshed) = (Arc::new(AtomicBool::new(false)), AtomicBool::new(false));
    let waiting = Arc::clone(&listed);
    let took = move |dir: &DrivePath| {
        match dir.path.as_str() {
            "" => {}
            "x" => refreshed.store(true, Ordering::SeqCst),
            "f0" => wait(&waiting),
            _ => wait(&refreshed),
        }
        0
    };
    let subfolders = |dir: &DrivePath| -> Vec<Item> {
        if dir.path.is_empty() {
            (0..6).map(|n| item(&format!("f{n}"), true, 1)).collect()
        } else {
            Vec::new()
        }
    };
    let temp = tempfile::tempdir().unwrap();
    let (cache, reads, _) = cache(temp.path(), took, subfolders);
    aged(&cache, "drive:g/x", Vec::new());
    cache.list(&path("drive:g")).unwrap();
    cache.list(&path("drive:g/x")).unwrap();
    listed.store(true, Ordering::SeqCst);
    settle(&cache);
    // The root, then at most the two reads ahead already running, then
    // the refresh (whose empty listing then replaces the rest).
    let order = reads.order();
    let refresh = order.iter().position(|dir| dir == "x");
    assert!(refresh.is_some_and(|at| at <= 3), "{order:?}");
}
