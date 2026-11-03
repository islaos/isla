//! Tests of the Drive preview copies: the size limits (before the copy,
//! and rclone's `--max-transfer` cut), reuse, eviction, and copies of
//! different files at once while one file is copied once.

use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::sync::Mutex;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::mpsc;
use std::time::{Duration, SystemTime};

use anyhow::Result;

use super::super::path::DrivePath;
use super::super::rclone;
use super::fetch::{self, Known, MAX_FILE};
use crate::fs::sys::lock;

fn write_copy(size: usize) -> impl Fn(&Path) -> Result<()> {
    move |to: &Path| Ok(std::fs::write(to, vec![b'x'; size])?)
}

/// A copy of `size` bytes that takes no room (sparse).
fn sparse_copy(size: i64) -> impl Fn(&Path) -> Result<()> {
    move |to: &Path| Ok(std::fs::File::create(to)?.set_len(size as u64)?)
}

/// What rclone 1.75 says when `copyto --max-transfer 64Mi --cutoff-mode
/// hard` passes the limit (it exits 8), after writing part of the file.
fn cut_copy(to: &Path) -> Result<()> {
    std::fs::write(to, b"part")?;
    let said = [
        "2026/11/03 16:17:47 NOTICE: a.pdf.44109333.partial: Removing partially written file on error: max transfer limit reached as set by --max-transfer",
        "2026/11/03 16:17:47 ERROR : a.pdf: Failed to copy: max transfer limit reached as set by --max-transfer",
        "2026/11/03 16:17:47 ERROR : Fatal error received - not attempting retries",
        "2026/11/03 16:17:47 NOTICE: Failed to copyto: max transfer limit reached as set by --max-transfer",
    ];
    Err(rclone::failure_of(said, "rclone exited with exit status: 8").into())
}

#[test]
fn fetch_refuses_big_files_and_reuses_copies() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("drive-preview");
    let file = DrivePath::parse("drive:r/Docs/a.pdf").unwrap();
    let big = Known { size: MAX_FILE as i64 + 1, mtime: 1 };
    let error = fetch::fetch(&root, &file, &big, &write_copy(1)).unwrap_err();
    assert_eq!(error.to_string(), "drive:tooBig");
    // Size unknown (a Google document, 0): rclone's cut, or a check after.
    let unknown = Known { size: 0, mtime: 1 };
    let error = fetch::fetch(&root, &file, &unknown, &cut_copy).unwrap_err();
    assert_eq!(error.to_string(), "drive:tooBig");
    let error = fetch::fetch(&root, &file, &unknown, &sparse_copy(MAX_FILE as i64 + 1)).unwrap_err();
    assert_eq!(error.to_string(), "drive:tooBig");
    assert_eq!(std::fs::read_dir(&root).unwrap().count(), 0, "a partial copy is left");
    let known = Known { size: 3, mtime: 1 };
    let local = fetch::fetch(&root, &file, &known, &write_copy(3)).unwrap();
    assert_eq!(local.file_name().unwrap(), "a.pdf");
    assert_eq!(std::fs::metadata(&root).unwrap().permissions().mode() & 0o777, 0o700);
    let fail = |_: &Path| -> Result<()> { anyhow::bail!("must not copy again") };
    assert_eq!(fetch::fetch(&root, &file, &known, &fail).unwrap(), local);
    // A newer version is another copy.
    let newer = Known { size: 3, mtime: 2 };
    assert_ne!(fetch::fetch(&root, &file, &newer, &write_copy(3)).unwrap(), local);
}

#[test]
fn fetch_evicts_the_least_recently_used() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("drive-preview");
    let size = 60 << 20;
    let known = Known { size, mtime: 1 };
    let mut copies = Vec::new();
    for (n, age) in [(1, 400), (2, 100), (3, 300), (4, 200)] {
        let file = DrivePath::parse(&format!("drive:r/{n}.pdf")).unwrap();
        let local = fetch::fetch(&root, &file, &known, &sparse_copy(size)).unwrap();
        let used = SystemTime::now() - Duration::from_secs(age);
        std::fs::File::open(local.parent().unwrap()).unwrap().set_modified(used).unwrap();
        copies.push(local);
    }
    // 4 x 60 MiB fit in 256 MiB; a fifth pushes out the oldest, 1.pdf.
    let fifth = DrivePath::parse("drive:r/5.pdf").unwrap();
    fetch::fetch(&root, &fifth, &known, &sparse_copy(size)).unwrap();
    let kept: Vec<bool> = copies.iter().map(|c| c.exists()).collect();
    assert_eq!(kept, [false, true, true, true]);
    // Then 3.pdf (300 s) before 4.pdf (200 s) and 2.pdf (100 s).
    let sixth = DrivePath::parse("drive:r/6.pdf").unwrap();
    fetch::fetch(&root, &sixth, &known, &sparse_copy(size)).unwrap();
    let kept: Vec<bool> = copies.iter().map(|c| c.exists()).collect();
    assert_eq!(kept, [false, true, false, true]);
}

#[test]
fn a_slow_copy_holds_back_only_its_own_file() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("drive-preview");
    let (a, b) = (DrivePath::parse("drive:r/a.pdf").unwrap(), DrivePath::parse("drive:r/b.pdf").unwrap());
    let known = Known { size: 3, mtime: 1 };
    let (started, on_start) = mpsc::channel();
    let (go, on_go) = mpsc::channel::<()>();
    let (on_go, copies) = (Mutex::new(on_go), AtomicUsize::new(0));
    let slow = |to: &Path| -> Result<()> {
        copies.fetch_add(1, Ordering::SeqCst);
        started.send(()).unwrap();
        lock(&on_go).recv().unwrap();
        write_copy(3)(to)
    };
    std::thread::scope(|scope| {
        let first = scope.spawn(|| fetch::fetch(&root, &a, &known, &slow));
        on_start.recv().unwrap();
        // Another file copies while a.pdf's copy runs.
        assert!(fetch::fetch(&root, &b, &known, &write_copy(3)).is_ok());
        // a.pdf again waits for that copy and reuses it.
        let second = scope.spawn(|| fetch::fetch(&root, &a, &known, &slow));
        std::thread::sleep(Duration::from_millis(100));
        assert!(!second.is_finished());
        go.send(()).unwrap();
        let (first, second) = (first.join().unwrap().unwrap(), second.join().unwrap().unwrap());
        assert_eq!(first, second);
    });
    assert_eq!(copies.load(Ordering::SeqCst), 1);
}
