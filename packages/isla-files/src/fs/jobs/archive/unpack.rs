//! Unpacks one archive's entries under a root folder: folders, files,
//! symlinks and hard links, each through the path checks; devices, pipes
//! and sockets are left out. Folder modes are set last.

use std::ffi::OsStr;
use std::fs::{File, FileTimes, OpenOptions};
use std::io::Write;
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::{OpenOptionsExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::time::SystemTime;

use anyhow::{Result, bail};

use super::ffi;
use super::format::bare_compressed;
use super::paths::{clear, make_parents, safe_path};
use super::reader::{Item, Reader};
use crate::fs::jobs::{Run, name_of};
use crate::fs::{names, sys};

/// A folder whose mode and mtime wait until everything inside is written.
type PendingDir = (PathBuf, u32, Option<SystemTime>);

/// One archive being unpacked under `root`.
struct Unpacker<'a> {
    reader: Reader,
    /// The archive's file name, for messages.
    name: String,
    root: &'a Path,
    /// Job bytes before this archive.
    base: u64,
    /// The archive file's size; progress is how far the reader is into it.
    size: u64,
    dirs: Vec<PendingDir>,
}

/// Writes every entry of `archive` under `root`.
pub(super) fn unpack(
    run: &mut Run,
    archive: &Path,
    root: &Path,
    buf: &mut [u8],
    base: u64,
    size: u64,
) -> Result<()> {
    let name = name_of(archive)?.to_owned();
    let reader = Reader::open(archive, bare_compressed(&name))?;
    let mut un = Unpacker { reader, name, root, base, size, dirs: Vec::new() };
    while let Some(item) = un.reader.next()? {
        run.check()?;
        if item.encrypted {
            return Err(un.reader.encrypted_error());
        }
        let Some(rel) = un.entry_path(&item)? else { continue };
        let target = root.join(&rel);
        make_parents(root, &rel, &un.name)?;
        run.set_current(&target);
        if let Some(link) = &item.hardlink {
            un.hard_link(link, &target)?;
            run.file_done();
            continue;
        }
        un.write_entry(run, item, target, buf)?;
        if un.reader.encrypted() {
            return Err(un.reader.encrypted_error());
        }
    }
    set_dir_modes(un.dirs)
}

impl Unpacker<'_> {
    /// Where `item` goes under the root; `None` skips it (the root itself).
    fn entry_path(&self, item: &Item) -> Result<Option<PathBuf>> {
        if self.reader.is_raw() {
            // A bare compressed file has one entry named "data".
            return Ok(Some(PathBuf::from(names::split_ext(&self.name, false).0)));
        }
        safe_path(&item.path, &self.name)
    }

    fn hard_link(&self, link: &[u8], target: &Path) -> Result<()> {
        let name = &self.name;
        let Some(source) = safe_path(link, name)? else { bail!("“{name}” holds a bad link") };
        make_parents(self.root, &source, name)?;
        clear(target)?;
        // linkat without AT_SYMLINK_FOLLOW links a symlink itself.
        std::fs::hard_link(self.root.join(&source), target).map_err(|e| sys::io_err(e, target))
    }
}

mod dirs;
use dirs::*;

mod entries;
