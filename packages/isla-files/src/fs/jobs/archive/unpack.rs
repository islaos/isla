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

    fn write_entry(&mut self, run: &mut Run, item: Item, target: PathBuf, buf: &mut [u8]) -> Result<()> {
        match item.kind {
            ffi::IFDIR => {
                make_dir(&target)?;
                self.dirs.push((target, item.perm, item.mtime));
            }
            ffi::IFLNK => {
                let link = item.symlink.unwrap_or_default();
                clear(&target)?;
                std::os::unix::fs::symlink(OsStr::from_bytes(&link), &target)
                    .map_err(|e| sys::io_err(e, &target))?;
                run.file_done();
            }
            ffi::IFREG => {
                self.write_file(run, &item, &target, buf)?;
                run.file_done();
            }
            // Devices, pipes and sockets are not extracted.
            _ => {}
        }
        Ok(())
    }

    fn write_file(&mut self, run: &mut Run, item: &Item, target: &Path, buf: &mut [u8]) -> Result<()> {
        clear(target)?;
        let mut file = OpenOptions::new()
            .write(true)
            .create_new(true)
            .mode(0o600)
            .custom_flags(libc::O_NOFOLLOW)
            .open(target)
            .map_err(|e| sys::io_err(e, target))?;
        self.copy_data(run, &mut file, target, buf)?;
        // Owner read always; setuid, setgid and sticky never.
        file.set_permissions(std::fs::Permissions::from_mode(item.perm & 0o777 | 0o400))?;
        if let Some(mtime) = item.mtime {
            file.set_times(FileTimes::new().set_modified(mtime))?;
        }
        Ok(())
    }

    /// The current entry's data into `file`, with progress.
    fn copy_data(&mut self, run: &mut Run, file: &mut File, target: &Path, buf: &mut [u8]) -> Result<()> {
        loop {
            run.check()?;
            let n = self.reader.read(buf)?;
            if n == 0 {
                return Ok(());
            }
            file.write_all(&buf[..n]).map_err(|e| sys::io_err(e, target))?;
            run.bytes = self.base + self.reader.position().min(self.size);
            run.tick();
        }
    }
}

/// A folder entry: an earlier folder of the name stays, anything else
/// gives way.
fn make_dir(target: &Path) -> Result<()> {
    match std::fs::symlink_metadata(target) {
        Ok(meta) if meta.is_dir() => {}
        Ok(_) => {
            clear(target)?;
            std::fs::create_dir(target).map_err(|e| sys::io_err(e, target))?;
        }
        Err(_) => std::fs::create_dir(target).map_err(|e| sys::io_err(e, target))?,
    }
    Ok(())
}

/// Folder modes last, children before parents, so read-only folders could
/// still be filled; the owner keeps rwx to manage them.
fn set_dir_modes(mut dirs: Vec<PendingDir>) -> Result<()> {
    dirs.sort_by(|a, b| b.0.cmp(&a.0));
    for (dir, perm, mtime) in dirs {
        std::fs::set_permissions(&dir, std::fs::Permissions::from_mode(perm & 0o777 | 0o700))
            .map_err(|e| sys::io_err(e, &dir))?;
        if let (Some(mtime), Ok(file)) = (mtime, File::open(&dir)) {
            let _ = file.set_times(FileTimes::new().set_modified(mtime));
        }
    }
    Ok(())
}
