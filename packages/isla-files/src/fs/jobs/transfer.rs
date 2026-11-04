//! Copy and move jobs: planning the sources, settling conflicts at each
//! target (skip, keep both, replace, merge folders), and moving by rename
//! or by copy and delete across file systems. A packed backup's version
//! link (`latest`, a symlink in `restic mount`) copies as the folder it
//! names.

use std::fs::Metadata;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow, bail};
use serde_json::Value;

use super::copy::copy_tree;
use super::progress::Run;
use super::registry::Policy;
use super::tree::{measure, name_of, remove_tree, rename_noreplace};
use crate::fs::{names, sys};

/// The parent of `path` resolved, joined with its own (unresolved) name.
fn resolved(path: &Path) -> Result<PathBuf> {
    let parent = path.parent().ok_or_else(|| anyhow!("cannot use {}", path.display()))?;
    let parent = std::fs::canonicalize(parent).map_err(|e| sys::io_err(e, parent))?;
    Ok(parent.join(name_of(path)?))
}

/// Copies (`mv` false) or moves `sources` into the directory `dest`. The
/// packed backups' mounts it reads from stay up until it ends.
pub fn transfer(run: &mut Run, sources: &[PathBuf], dest: &Path, mv: bool) -> Result<()> {
    let _held = crate::drive::hold_packed(sources);
    transfer_in(run, sources, dest, mv, &crate::drive::packed_root())
}

/// `transfer` with the packed backups mounted under `packed`.
pub(super) fn transfer_in(
    run: &mut Run,
    sources: &[PathBuf],
    dest: &Path,
    mv: bool,
    packed: &Path,
) -> Result<()> {
    let dest = std::fs::canonicalize(dest).map_err(|e| sys::io_err(e, dest))?;
    if !dest.is_dir() {
        bail!("{} is not a folder", dest.display());
    }
    let plan = plan(run, sources, &dest, mv, packed)?;
    run.event("running", Value::Null);
    for (source, meta) in plan {
        run.check()?;
        let name = name_of(&source)?.to_owned();
        let same_dir = source.parent() == Some(dest.as_path());
        if same_dir && mv {
            // Moving a file onto itself: nothing to do.
            run.count_tree(&source);
            continue;
        }
        let target = if same_dir { names::keep_both(&dest, &name, meta.is_dir()) } else { dest.join(&name) };
        if let Some(path) = place(run, &source, &meta, target, mv)? {
            run.results.push(path.to_string_lossy().into_owned());
        }
    }
    Ok(())
}

/// Resolves every source, refuses a folder into itself, and adds the
/// sizes to the job's totals.
fn plan(
    run: &mut Run,
    sources: &[PathBuf],
    dest: &Path,
    mv: bool,
    packed: &Path,
) -> Result<Vec<(PathBuf, Metadata)>> {
    let mut plan = Vec::new();
    for source in sources {
        let source = resolved(source)?;
        let (meta, tree) = source_meta(&source, packed)?;
        if meta.is_dir() && dest.starts_with(&source) {
            let verb = if mv { "move" } else { "copy" };
            bail!("Cannot {verb} “{}” into itself", name_of(&source)?);
        }
        let (bytes, files) = measure(&tree);
        run.total_bytes += bytes;
        run.total_files += files;
        plan.push((source, meta));
    }
    Ok(plan)
}

/// What `source` is, and the tree to measure. In a packed backup's mount
/// under `packed`, a symlink in the listings above the versions' contents
/// (`<remote>/tags/<tag>/latest`, at most four levels down) points to a
/// version folder: it counts as that folder, still copied under its own
/// name. Links inside a version are the backed up files' own and stay
/// links.
fn source_meta(source: &Path, packed: &Path) -> Result<(Metadata, PathBuf)> {
    let meta = std::fs::symlink_metadata(source).map_err(|e| sys::io_err(e, source))?;
    let listing = source.strip_prefix(packed).is_ok_and(|rest| rest.components().count() <= 4);
    if meta.is_symlink() && listing {
        let real = std::fs::canonicalize(source).map_err(|e| sys::io_err(e, source))?;
        let real_meta = std::fs::metadata(&real).map_err(|e| sys::io_err(e, &real))?;
        if real_meta.is_dir() {
            return Ok((real_meta, real));
        }
    }
    Ok((meta, source.to_owned()))
}

/// Puts `source` at `target`, settling a conflict first. Returns the path
/// written, or `None` when skipped.
pub(super) fn place(
    run: &mut Run,
    source: &Path,
    meta: &Metadata,
    target: PathBuf,
    mv: bool,
) -> Result<Option<PathBuf>> {
    run.check()?;
    let mut target = target;
    if let Ok(existing) = std::fs::symlink_metadata(&target) {
        if existing.dev() == meta.dev() && existing.ino() == meta.ino() {
            run.count_tree(source);
            return Ok(None);
        }
        match run.decide(source, &target)? {
            Policy::Skip => {
                run.count_tree(source);
                return Ok(None);
            }
            Policy::Rename => {
                let parent = target.parent().unwrap_or(Path::new("/")).to_path_buf();
                target = names::keep_both(&parent, name_of(&target)?, meta.is_dir());
            }
            Policy::Replace if meta.is_dir() && existing.is_dir() => {
                // Folder onto folder merges, asking again for clashing children.
                merge(run, source, &target, mv)?;
                return Ok(Some(target));
            }
            Policy::Replace | Policy::Ask => remove_tree(None, &target)?,
        }
    }
    if mv {
        move_to(run, source, meta, &target)?;
    } else {
        copy_tree(run, source, meta, &target)?;
    }
    Ok(Some(target))
}

fn merge(run: &mut Run, source: &Path, target: &Path, mv: bool) -> Result<()> {
    let children = std::fs::read_dir(source).map_err(|e| sys::io_err(e, source))?;
    for child in children {
        let child = child?;
        let meta = std::fs::symlink_metadata(child.path())?;
        place(run, &child.path(), &meta, target.join(child.file_name()), mv)?;
    }
    if mv {
        // Skipped children keep the source folder alive; that is fine.
        let _ = std::fs::remove_dir(source);
    }
    Ok(())
}

/// Moves one tree: a rename on the same file system, else copy and delete.
pub(super) fn move_to(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
    run.set_current(source);
    match rename_noreplace(source, target) {
        Ok(()) => {
            run.count_tree(target);
            Ok(())
        }
        Err(e) if e.raw_os_error() == Some(libc::EXDEV) => {
            copy_tree(run, source, meta, target)?;
            remove_tree(None, source)
        }
        Err(e) => Err(sys::io_err(e, source)),
    }
}
