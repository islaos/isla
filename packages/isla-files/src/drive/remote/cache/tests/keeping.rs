// Tests of the LRU cap, restarts, drops and the prefetch cap.

use super::*;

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
    let backup = super::super::super::super::config::Backup {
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
