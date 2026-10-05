//! The trash, delete, restore and empty trash jobs, on top of the trash
//! store in `fs::trash`.

use std::path::PathBuf;

use anyhow::Result;

use super::progress::Run;
use super::transfer::move_to;
use super::tree::{measure, remove_tree};
use crate::fs::{sys, trash};

pub fn trash_paths(run: &mut Run, paths: &[PathBuf]) -> Result<()> {
    run.total_files = paths.len() as u64;
    for path in paths {
        run.check()?;
        run.set_current(path);
        let item = trash::trash(path)?;
        run.results.push(item.to_string_lossy().into_owned());
        run.file_done();
    }
    Ok(())
}

/// Deletes forever; items inside a trash also lose their info file.
pub fn delete_paths(run: &mut Run, paths: &[PathBuf]) -> Result<()> {
    for path in paths {
        let (bytes, files) = measure(path);
        run.total_bytes += bytes;
        run.total_files += files;
    }
    for path in paths {
        remove_tree(Some(run), path)?;
        trash::forget(path);
    }
    Ok(())
}

pub fn restore_paths(run: &mut Run, items: &[PathBuf]) -> Result<()> {
    run.total_files = items.len() as u64;
    for item in items {
        run.check()?;
        let target = trash::restore_target(item)?;
        if let Some(parent) = target.parent() {
            std::fs::create_dir_all(parent).map_err(|e| sys::io_err(e, parent))?;
        }
        let meta = std::fs::symlink_metadata(item).map_err(|e| sys::io_err(e, item))?;
        let files_before = run.files;
        move_to(run, item, &meta, &target)?;
        // Progress here is per item, whatever the tree held.
        run.files = files_before + 1;
        trash::forget(item);
        run.results.push(target.to_string_lossy().into_owned());
    }
    Ok(())
}

pub fn empty_trash(run: &mut Run) -> Result<()> {
    let items = trash::items();
    for item in &items {
        let (bytes, files) = measure(item);
        run.total_bytes += bytes;
        run.total_files += files;
    }
    for item in &items {
        remove_tree(Some(run), item)?;
    }
    for leftover in trash::leftovers() {
        let _ = std::fs::remove_file(leftover);
    }
    Ok(())
}
