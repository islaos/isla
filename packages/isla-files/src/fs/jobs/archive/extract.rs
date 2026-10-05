//! The `extract` job: checks the archives, unpacks each into a hidden
//! staging folder next to its destination, then moves the result into place
//! settling conflicts like a move.

use std::io::ErrorKind;
use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow, bail};
use serde_json::Value;

use super::format::folder_name;
use super::unpack::unpack;
use super::{BUF, Utf8Locale};
use crate::fs::jobs::{Run, name_of, place, remove_tree};
use crate::fs::sys;

/// The hidden folder an archive unpacks into, on the destination's file
/// system so the results move into place with a rename. Dropping it
/// removes whatever is left (skipped items, a failed or cancelled job).
struct Staging {
    path: PathBuf,
}

impl Staging {
    fn create(into: &Path) -> Result<Staging> {
        for _ in 0..100 {
            let path = into.join(format!(".isla-extract-{}-{}", std::process::id(), crate::proto::next_id()));
            match std::fs::create_dir(&path) {
                Ok(()) => return Ok(Staging { path }),
                Err(e) if e.kind() == ErrorKind::AlreadyExists => continue,
                Err(e) => return Err(sys::io_err(e, into)),
            }
        }
        bail!("no free staging folder in {}", into.display())
    }
}

impl Drop for Staging {
    fn drop(&mut self) {
        if std::fs::symlink_metadata(&self.path).is_ok() {
            let _ = remove_tree(None, &self.path);
        }
    }
}

/// One archive to unpack: its path, the folder it goes into, its size.
type Planned = (PathBuf, PathBuf, u64);

/// Unpacks `archives`, each into `dest` or its own folder. `folder` always
/// makes a folder named after the archive; otherwise ("smart") a single
/// top-level item goes straight in and several get the folder.
pub fn extract(run: &mut Run, archives: &[PathBuf], dest: Option<&Path>, folder: bool) -> Result<()> {
    let plan = plan(run, archives, dest)?;
    run.event("running", Value::Null);
    let _locale = Utf8Locale::enter();
    let mut buf = vec![0u8; BUF];
    for (archive, into, size) in plan {
        run.check()?;
        let base = run.bytes;
        let staging = Staging::create(&into)?;
        unpack(run, &archive, &staging.path, &mut buf, base, size)?;
        run.bytes = base + size;
        settle(run, &archive, &staging.path, &into, folder)?;
    }
    // Entries are only known once read; the last event carries the count.
    run.total_files = run.files;
    Ok(())
}

/// Checks every archive and its destination before anything is written,
/// counting their sizes into the job's total.
fn plan(run: &mut Run, archives: &[PathBuf], dest: Option<&Path>) -> Result<Vec<Planned>> {
    let mut plan = Vec::new();
    for archive in archives {
        let meta = std::fs::metadata(archive).map_err(|e| sys::io_err(e, archive))?;
        if meta.is_dir() {
            bail!("“{}” is a folder, not an archive", name_of(archive)?);
        }
        let into = match dest {
            Some(dest) => dest.to_path_buf(),
            None => {
                archive.parent().ok_or_else(|| anyhow!("cannot use {}", archive.display()))?.to_path_buf()
            }
        };
        let into = std::fs::canonicalize(&into).map_err(|e| sys::io_err(e, &into))?;
        if !into.is_dir() {
            bail!("{} is not a folder", into.display());
        }
        run.total_bytes += meta.len();
        plan.push((archive.clone(), into, meta.len()));
    }
    Ok(plan)
}

/// Moves what `archive` unpacked into `staging` to `into`, settling
/// conflicts like a move.
fn settle(run: &mut Run, archive: &Path, staging: &Path, into: &Path, folder: bool) -> Result<()> {
    let mut top = Vec::new();
    for child in std::fs::read_dir(staging).map_err(|e| sys::io_err(e, staging))? {
        top.push(child?.path());
    }
    // Progress already counted the archive; placing it adds nothing.
    let (bytes, files) = (run.bytes, run.files);
    let placed = if !folder && top.len() == 1 {
        let item = top.remove(0);
        let meta = std::fs::symlink_metadata(&item).map_err(|e| sys::io_err(e, &item))?;
        let target = into.join(name_of(&item)?);
        place(run, &item, &meta, target, true)?
    } else {
        // The staging folder itself becomes the archive's folder.
        let meta = std::fs::symlink_metadata(staging).map_err(|e| sys::io_err(e, staging))?;
        place(run, staging, &meta, into.join(folder_name(name_of(archive)?)), true)?
    };
    run.bytes = bytes;
    run.files = files;
    if let Some(path) = placed {
        run.results.push(path.to_string_lossy().into_owned());
    }
    Ok(())
}
