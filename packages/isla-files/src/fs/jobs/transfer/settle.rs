// Putting a source at its target: conflicts, merges, moves.

use super::*;

/// Puts `source` at `target`, settling a conflict first. Returns the path
/// written, or `None` when skipped.
pub(in super::super) fn place(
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

pub(super) fn merge(run: &mut Run, source: &Path, target: &Path, mv: bool) -> Result<()> {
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
pub(in super::super) fn move_to(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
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
