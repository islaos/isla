//! The `compress` job: writes the chosen items into a hidden temp archive
//! (folders recursively, symlinks as links), then gives it its name,
//! settling a conflict with an existing file.

use std::fs::{File, Metadata};
use std::io::{ErrorKind, Read};
use std::path::{Path, PathBuf};

use anyhow::{Result, bail};
use serde_json::Value;

use super::format::archive_name;
use super::writer::Writer;
use super::{BUF, Format, Utf8Locale};
use crate::fs::jobs::{Policy, Run, measure, name_of, remove_tree, rename_noreplace};
use crate::fs::{names, sys};

/// The hidden file an archive is written to before it takes its name;
/// removed when dropped unless kept.
struct Temp {
    path: PathBuf,
    keep: bool,
}

impl Drop for Temp {
    fn drop(&mut self) {
        if !self.keep {
            let _ = std::fs::remove_file(&self.path);
        }
    }
}

/// Writes `paths` (each at the top of the archive under its own name) to
/// `name` plus the format's extension in `dest`. The default name is the
/// single item's, else "Archive".
pub fn compress(
    run: &mut Run,
    paths: &[PathBuf],
    dest: &Path,
    name: Option<&str>,
    format: Format,
) -> Result<()> {
    let dest = std::fs::canonicalize(dest).map_err(|e| sys::io_err(e, dest))?;
    if !dest.is_dir() {
        bail!("{} is not a folder", dest.display());
    }
    let name = match name {
        Some(name) => name.to_owned(),
        None if paths.len() == 1 => name_of(&paths[0])?.to_owned(),
        None => "Archive".to_owned(),
    };
    let file_name = archive_name(&name, format);
    names::check_name(&file_name)?;
    let target = dest.join(&file_name);
    if run.policy == Policy::Skip && std::fs::symlink_metadata(&target).is_ok() {
        return Ok(());
    }
    measure_all(run, paths)?;
    run.event("running", Value::Null);
    // Hidden, and ending like the archive so a conflict shows its kind.
    let mut temp = Temp {
        path: dest.join(format!(".isla-{}-{}-{file_name}", std::process::id(), crate::proto::next_id())),
        keep: false,
    };
    write_archive(run, paths, &temp.path, format)?;
    let Some(target) = take_name(run, &temp.path, target, &dest, &file_name)? else { return Ok(()) };
    temp.keep = true;
    run.results.push(target.to_string_lossy().into_owned());
    Ok(())
}

/// Counts every item's bytes and files into the job's totals.
fn measure_all(run: &mut Run, paths: &[PathBuf]) -> Result<()> {
    for path in paths {
        std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
        let (bytes, files) = measure(path);
        run.total_bytes += bytes;
        run.total_files += files;
    }
    Ok(())
}

/// Writes the whole archive of `paths` to `temp`.
fn write_archive(run: &mut Run, paths: &[PathBuf], temp: &Path, format: Format) -> Result<()> {
    let _locale = Utf8Locale::enter();
    let writer = Writer::create(temp, format)?;
    let mut packer = Packer { writer, skip: temp, buf: vec![0u8; BUF] };
    for path in paths {
        packer.add_tree(run, path, Path::new(name_of(path)?))?;
    }
    packer.writer.finish()
}

/// Moves the finished `temp` to `target`, asking about an existing one:
/// the final path, or `None` when skipped.
fn take_name(
    run: &mut Run,
    temp: &Path,
    mut target: PathBuf,
    dest: &Path,
    file_name: &str,
) -> Result<Option<PathBuf>> {
    let mut replace = false;
    if let Ok(existing) = std::fs::symlink_metadata(&target) {
        match run.decide(temp, &target)? {
            Policy::Skip => return Ok(None),
            Policy::Rename => target = names::keep_both(dest, file_name, false),
            Policy::Replace | Policy::Ask => {
                if existing.is_dir() {
                    remove_tree(None, &target)?;
                }
                replace = true;
            }
        }
    }
    if replace {
        std::fs::rename(temp, &target).map_err(|e| sys::io_err(e, &target))?;
    } else {
        rename_noreplace(temp, &target).map_err(|e| sys::io_err(e, &target))?;
    }
    Ok(Some(target))
}

/// The archive being written; `skip` is its own temp file, never added.
struct Packer<'a> {
    writer: Writer,
    skip: &'a Path,
    buf: Vec<u8>,
}

impl Packer<'_> {
    /// Adds `path` as `rel`, folders with everything inside; symlinks stay
    /// links.
    fn add_tree(&mut self, run: &mut Run, path: &Path, rel: &Path) -> Result<()> {
        run.check()?;
        if path == self.skip {
            return Ok(());
        }
        let meta = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
        run.set_current(path);
        let kind = meta.file_type();
        if kind.is_symlink() {
            self.add_link(run, path, rel, &meta)
        } else if kind.is_dir() {
            self.add_dir(run, path, rel, &meta)
        } else if kind.is_file() {
            self.add_file(run, path, rel, &meta)
        } else {
            // Sockets, pipes and devices are not archived.
            run.file_done();
            Ok(())
        }
    }

    fn add_link(&mut self, run: &mut Run, path: &Path, rel: &Path, meta: &Metadata) -> Result<()> {
        let link = std::fs::read_link(path).map_err(|e| sys::io_err(e, path))?;
        self.writer.header(rel, meta, Some(&link))?;
        // `measure` counted the link's own size; keep the totals even.
        run.add_bytes(meta.len());
        run.file_done();
        Ok(())
    }

    fn add_dir(&mut self, run: &mut Run, path: &Path, rel: &Path, meta: &Metadata) -> Result<()> {
        self.writer.header(rel, meta, None)?;
        let mut children = Vec::new();
        for child in std::fs::read_dir(path).map_err(|e| sys::io_err(e, path))? {
            children.push(child?.file_name());
        }
        children.sort();
        for child in children {
            self.add_tree(run, &path.join(&child), &rel.join(&child))?;
        }
        Ok(())
    }

    fn add_file(&mut self, run: &mut Run, path: &Path, rel: &Path, meta: &Metadata) -> Result<()> {
        let mut file = File::open(path).map_err(|e| sys::io_err(e, path))?;
        self.writer.header(rel, meta, None)?;
        // Exactly the size in the header, even if the file changes now.
        let mut left = meta.len();
        while left > 0 {
            run.check()?;
            let want = self.buf.len().min(left as usize);
            let n = match file.read(&mut self.buf[..want]) {
                Ok(0) => break,
                Ok(n) => n,
                Err(e) if e.kind() == ErrorKind::Interrupted => continue,
                Err(e) => return Err(sys::io_err(e, path)),
            };
            self.writer.data(&self.buf[..n])?;
            left -= n as u64;
            run.add_bytes(n as u64);
        }
        run.file_done();
        Ok(())
    }
}
