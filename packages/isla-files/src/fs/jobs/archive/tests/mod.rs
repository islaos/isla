//! Shared fixtures for the archive tests: a sample tree, synchronous jobs,
//! tree comparison and hand-made archives.

use std::fs::File;
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use anyhow::Result;

use super::writer::Writer;
use super::{Format, compress, extract};
use crate::fs::jobs::{Outcome, Policy, Run, Sink, register, run as run_job};

mod conflicts;
mod round_trip;
mod safety;

fn quiet() -> Sink {
    Arc::new(|_| {})
}

fn sync(kind: &'static str, policy: Policy, work: impl FnOnce(&mut Run) -> Result<()>) -> Outcome {
    run_job(register(), kind, policy, quiet(), work)
}

fn old() -> SystemTime {
    UNIX_EPOCH + Duration::from_secs(1_000_000_000)
}

/// src/{a.txt (0640, old mtime), run.sh (0755), sub/b.txt, link -> a.txt, empty/}
fn tree(root: &Path) -> PathBuf {
    let src = root.join("src");
    std::fs::create_dir_all(src.join("sub")).unwrap();
    std::fs::create_dir(src.join("empty")).unwrap();
    std::fs::write(src.join("a.txt"), "aaa").unwrap();
    std::fs::write(src.join("run.sh"), "#!/bin/sh\n").unwrap();
    std::fs::write(src.join("sub/b.txt"), "bb".repeat(5000)).unwrap();
    std::os::unix::fs::symlink("a.txt", src.join("link")).unwrap();
    std::fs::set_permissions(src.join("a.txt"), std::fs::Permissions::from_mode(0o640)).unwrap();
    std::fs::set_permissions(src.join("run.sh"), std::fs::Permissions::from_mode(0o755)).unwrap();
    File::options().write(true).open(src.join("a.txt")).unwrap().set_modified(old()).unwrap();
    src
}

fn mkdir(path: PathBuf) -> PathBuf {
    std::fs::create_dir_all(&path).unwrap();
    path
}

/// Same names, kinds, contents, link targets, modes and file mtimes.
fn assert_same(a: &Path, b: &Path) {
    let (ma, mb) = (std::fs::symlink_metadata(a).unwrap(), std::fs::symlink_metadata(b).unwrap());
    assert_eq!(ma.file_type(), mb.file_type(), "{}", b.display());
    if ma.file_type().is_symlink() {
        assert_eq!(std::fs::read_link(a).unwrap(), std::fs::read_link(b).unwrap());
        return;
    }
    assert_eq!(ma.mode() & 0o777, mb.mode() & 0o777, "{}", b.display());
    if ma.is_dir() {
        let list = |p: &Path| {
            let mut names: Vec<_> = std::fs::read_dir(p).unwrap().map(|e| e.unwrap().file_name()).collect();
            names.sort();
            names
        };
        let names = list(a);
        assert_eq!(names, list(b), "{}", b.display());
        for name in names {
            assert_same(&a.join(&name), &b.join(&name));
        }
    } else {
        assert_eq!(std::fs::read(a).unwrap(), std::fs::read(b).unwrap());
        assert_eq!(ma.mtime(), mb.mtime(), "{}", b.display());
    }
}

fn staging_left(dir: &Path) -> Vec<String> {
    std::fs::read_dir(dir)
        .unwrap()
        .map(|e| e.unwrap().file_name().to_string_lossy().into_owned())
        .filter(|n| n.starts_with(".isla"))
        .collect()
}

fn pack(paths: &[PathBuf], dest: &Path, name: Option<&str>, format: Format) -> PathBuf {
    let out = sync("compress", Policy::Ask, |run| compress(run, paths, dest, name, format));
    assert_eq!(out.state, "done", "{}", out.error);
    PathBuf::from(&out.results[0])
}

fn unpack_to(archive: &Path, dest: &Path, folder: bool, policy: Policy) -> Outcome {
    sync("extract", policy, |run| extract(run, &[archive.to_path_buf()], Some(dest), folder))
}

/// A hand-made entry: (path, kind, link target, data).
type Entry<'a> = (&'a [u8], libc::mode_t, Option<&'a [u8]>, &'a [u8]);

/// An archive with hand-made entries.
fn crafted(path: &Path, entries: &[Entry]) {
    let mut writer = Writer::create(path, Format::TarGz).unwrap();
    for (name, kind, link, data) in entries {
        writer.entry(name, *kind, 0o644, data.len() as u64, (0, 0), (0, 0), *link).unwrap();
        writer.data(data).unwrap();
    }
    writer.finish().unwrap();
}
