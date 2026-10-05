//! Archives as jobs: `extract` unpacks whatever libarchive reads (zip, tar
//! with any filter, 7z, rar, iso, single compressed files) through a hidden
//! staging folder, `compress` writes zip or tar.gz. PROTOCOL.md, "Archives".

use std::ffi::{CStr, CString, OsStr};
use std::fs::{File, FileTimes, Metadata, OpenOptions};
use std::io::{ErrorKind, Read, Write};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::{MetadataExt, OpenOptionsExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use anyhow::{Result, anyhow, bail};
use serde_json::Value;

use super::{Policy, Run, measure, name_of, place, remove_tree, rename_noreplace};
use crate::fs::{names, sys};

const BUF: usize = 1 << 20;

/// The few libarchive calls the core makes (libarchive.so, found through
/// pkg-config by build.rs).
#[allow(non_camel_case_types)]
mod ffi {
    use libc::{c_char, c_int, c_long, c_uint, c_void, mode_t, size_t, ssize_t, time_t};

    pub enum archive {}
    pub enum archive_entry {}

    pub const OK: c_int = 0;
    pub const EOF: c_int = 1;
    pub const RETRY: c_int = -10;
    pub const WARN: c_int = -20;
    pub const FORMAT_BASE_MASK: c_int = 0xff0000;
    pub const FORMAT_RAW: c_int = 0x90000;
    pub const IFMT: mode_t = 0o170000;
    pub const IFREG: mode_t = 0o100000;
    pub const IFLNK: mode_t = 0o120000;
    pub const IFDIR: mode_t = 0o040000;

    unsafe extern "C" {
        pub fn archive_read_new() -> *mut archive;
        pub fn archive_read_support_filter_all(a: *mut archive) -> c_int;
        pub fn archive_read_support_format_all(a: *mut archive) -> c_int;
        pub fn archive_read_support_format_raw(a: *mut archive) -> c_int;
        pub fn archive_read_open_filename(a: *mut archive, path: *const c_char, block: size_t) -> c_int;
        pub fn archive_read_next_header(a: *mut archive, entry: *mut *mut archive_entry) -> c_int;
        pub fn archive_read_data(a: *mut archive, buf: *mut c_void, size: size_t) -> ssize_t;
        pub fn archive_read_has_encrypted_entries(a: *mut archive) -> c_int;
        pub fn archive_read_free(a: *mut archive) -> c_int;
        pub fn archive_filter_bytes(a: *mut archive, n: c_int) -> i64;
        pub fn archive_format(a: *mut archive) -> c_int;
        pub fn archive_error_string(a: *mut archive) -> *const c_char;

        pub fn archive_write_new() -> *mut archive;
        pub fn archive_write_set_format_zip(a: *mut archive) -> c_int;
        pub fn archive_write_set_format_pax_restricted(a: *mut archive) -> c_int;
        pub fn archive_write_add_filter_gzip(a: *mut archive) -> c_int;
        pub fn archive_write_open_filename(a: *mut archive, path: *const c_char) -> c_int;
        pub fn archive_write_header(a: *mut archive, entry: *mut archive_entry) -> c_int;
        pub fn archive_write_data(a: *mut archive, buf: *const c_void, size: size_t) -> ssize_t;
        pub fn archive_write_close(a: *mut archive) -> c_int;
        pub fn archive_write_free(a: *mut archive) -> c_int;

        pub fn archive_entry_new() -> *mut archive_entry;
        pub fn archive_entry_clear(e: *mut archive_entry) -> *mut archive_entry;
        pub fn archive_entry_free(e: *mut archive_entry);
        pub fn archive_entry_pathname(e: *mut archive_entry) -> *const c_char;
        pub fn archive_entry_symlink(e: *mut archive_entry) -> *const c_char;
        pub fn archive_entry_hardlink(e: *mut archive_entry) -> *const c_char;
        pub fn archive_entry_filetype(e: *mut archive_entry) -> mode_t;
        pub fn archive_entry_perm(e: *mut archive_entry) -> mode_t;
        pub fn archive_entry_mtime(e: *mut archive_entry) -> time_t;
        pub fn archive_entry_mtime_nsec(e: *mut archive_entry) -> c_long;
        pub fn archive_entry_mtime_is_set(e: *mut archive_entry) -> c_int;
        pub fn archive_entry_is_encrypted(e: *mut archive_entry) -> c_int;
        pub fn archive_entry_copy_pathname(e: *mut archive_entry, path: *const c_char);
        pub fn archive_entry_copy_symlink(e: *mut archive_entry, target: *const c_char);
        pub fn archive_entry_set_filetype(e: *mut archive_entry, kind: c_uint);
        pub fn archive_entry_set_perm(e: *mut archive_entry, perm: mode_t);
        pub fn archive_entry_set_size(e: *mut archive_entry, size: i64);
        pub fn archive_entry_set_mtime(e: *mut archive_entry, secs: time_t, nsec: c_long);
        pub fn archive_entry_set_uid(e: *mut archive_entry, uid: i64);
        pub fn archive_entry_set_gid(e: *mut archive_entry, gid: i64);
    }

    // Writers only the tests need, for fixtures of the formats the island
    // reads but does not write.
    #[cfg(test)]
    unsafe extern "C" {
        pub fn archive_write_add_filter_xz(a: *mut archive) -> c_int;
        pub fn archive_write_add_filter_zstd(a: *mut archive) -> c_int;
        pub fn archive_write_add_filter_bzip2(a: *mut archive) -> c_int;
        pub fn archive_write_set_format_7zip(a: *mut archive) -> c_int;
        pub fn archive_write_set_format_raw(a: *mut archive) -> c_int;
        pub fn archive_write_set_options(a: *mut archive, options: *const c_char) -> c_int;
        pub fn archive_write_set_passphrase(a: *mut archive, passphrase: *const c_char) -> c_int;
    }
}

/// What `compress` writes.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Format {
    Zip,
    TarGz,
    #[cfg(test)]
    TarXz,
    #[cfg(test)]
    TarZst,
    #[cfg(test)]
    TarBz2,
    #[cfg(test)]
    SevenZip,
    /// A single file through gzip, no container.
    #[cfg(test)]
    RawGz,
    /// Zip with traditional PKWARE encryption, password "secret".
    #[cfg(test)]
    ZipCrypt,
}

impl Format {
    pub fn parse(text: &str) -> Result<Format> {
        Ok(match text {
            "zip" => Format::Zip,
            "tar.gz" => Format::TarGz,
            other => bail!("unknown archive format `{other}`"),
        })
    }

    fn ext(self) -> &'static str {
        match self {
            Format::Zip => ".zip",
            Format::TarGz => ".tar.gz",
            #[cfg(test)]
            Format::TarXz => ".tar.xz",
            #[cfg(test)]
            Format::TarZst => ".tar.zst",
            #[cfg(test)]
            Format::TarBz2 => ".tar.bz2",
            #[cfg(test)]
            Format::SevenZip => ".7z",
            #[cfg(test)]
            Format::RawGz => ".gz",
            #[cfg(test)]
            Format::ZipCrypt => ".zip",
        }
    }
}

fn cstring(bytes: &[u8]) -> Result<CString> {
    CString::new(bytes).map_err(|_| anyhow!("a name holds a NUL byte"))
}

/// libarchive converts entry names through the thread's locale, and the
/// core never calls setlocale (C, ASCII); this thread reads and writes them
/// as UTF-8 until dropped.
struct Utf8Locale {
    old: libc::locale_t,
    new: libc::locale_t,
}

impl Utf8Locale {
    fn enter() -> Option<Utf8Locale> {
        // SAFETY: newlocale gets a valid name and no base; uselocale gets
        // the locale it just made, which lives until drop.
        unsafe {
            let new = libc::newlocale(libc::LC_CTYPE_MASK, c"C.UTF-8".as_ptr(), std::ptr::null_mut());
            if new.is_null() {
                return None;
            }
            let old = libc::uselocale(new);
            Some(Utf8Locale { old, new })
        }
    }
}

impl Drop for Utf8Locale {
    fn drop(&mut self) {
        // SAFETY: `old` was this thread's locale; `new` is in use by no one
        // once it is switched back.
        unsafe {
            libc::uselocale(self.old);
            libc::freelocale(self.new);
        }
    }
}

/// An archive open for reading.
struct Reader {
    a: *mut ffi::archive,
    name: String,
    /// libarchive crashes asking a handle that never opened about
    /// encryption (no format is chosen yet).
    open: bool,
}

/// One entry's header; valid until the next `Reader::next`.
struct Item {
    path: Vec<u8>,
    kind: libc::mode_t,
    perm: u32,
    mtime: Option<SystemTime>,
    symlink: Option<Vec<u8>>,
    hardlink: Option<Vec<u8>>,
    encrypted: bool,
}

fn owned(text: *const libc::c_char) -> Option<Vec<u8>> {
    // SAFETY: libarchive returns NULL or a NUL-terminated string that
    // stays valid until the entry changes; it is copied right away.
    (!text.is_null()).then(|| unsafe { CStr::from_ptr(text) }.to_bytes().to_vec())
}

fn looks_encrypted(detail: &str) -> bool {
    let lower = detail.to_ascii_lowercase();
    lower.contains("encrypt") || lower.contains("passphrase") || lower.contains("password")
}

impl Reader {
    /// `raw` also accepts a bare compressed file (`notes.txt.gz`) as one
    /// entry; real formats still win when the data is one.
    fn open(path: &Path, raw: bool) -> Result<Reader> {
        let c = cstring(path.as_os_str().as_bytes())?;
        let name = name_of(path)?.to_owned();
        // SAFETY: archive_read_new returns a fresh handle or NULL; Drop
        // frees it on every path below.
        let a = unsafe { ffi::archive_read_new() };
        if a.is_null() {
            bail!("libarchive is out of memory");
        }
        let mut reader = Reader { a, name, open: false };
        // SAFETY: `a` is a valid read handle and `c` a valid C string.
        let rc = unsafe {
            ffi::archive_read_support_filter_all(a);
            ffi::archive_read_support_format_all(a);
            if raw {
                ffi::archive_read_support_format_raw(a);
            }
            ffi::archive_read_open_filename(a, c.as_ptr(), 1 << 16)
        };
        if rc != ffi::OK {
            return Err(reader.error());
        }
        reader.open = true;
        Ok(reader)
    }

    /// The failure as the user reads it: encrypted archives get their own.
    fn error(&self) -> anyhow::Error {
        // SAFETY: `a` is valid; the string is copied before the next call.
        let detail = owned(unsafe { ffi::archive_error_string(self.a) })
            .map(|b| String::from_utf8_lossy(&b).into_owned())
            .unwrap_or_else(|| "unknown error".into());
        if self.encrypted() || looks_encrypted(&detail) {
            self.encrypted_error()
        } else {
            anyhow!("Cannot extract “{}”: {detail}", self.name)
        }
    }

    fn encrypted_error(&self) -> anyhow::Error {
        anyhow!("“{}” is password-protected; encrypted archives are not supported", self.name)
    }

    fn encrypted(&self) -> bool {
        // SAFETY: `a` is a valid read handle with a format chosen.
        self.open && unsafe { ffi::archive_read_has_encrypted_entries(self.a) > 0 }
    }

    fn is_raw(&self) -> bool {
        // SAFETY: `a` is a valid read handle.
        unsafe { ffi::archive_format(self.a) & ffi::FORMAT_BASE_MASK == ffi::FORMAT_RAW }
    }

    /// Bytes of the archive file consumed so far.
    fn position(&self) -> u64 {
        // SAFETY: `a` is a valid read handle; -1 is the raw input.
        unsafe { ffi::archive_filter_bytes(self.a, -1) }.max(0) as u64
    }

    fn next(&mut self) -> Result<Option<Item>> {
        let mut entry = std::ptr::null_mut();
        loop {
            // SAFETY: `a` is valid and `entry` a writable pointer slot.
            let rc = unsafe { ffi::archive_read_next_header(self.a, &mut entry) };
            match rc {
                ffi::EOF => return Ok(None),
                ffi::RETRY => continue,
                ffi::OK | ffi::WARN => break,
                _ => return Err(self.error()),
            }
        }
        // SAFETY: `entry` belongs to `a` and is valid until the next header.
        unsafe {
            let mtime = (ffi::archive_entry_mtime_is_set(entry) != 0).then(|| {
                let secs = ffi::archive_entry_mtime(entry);
                let nsec = ffi::archive_entry_mtime_nsec(entry).clamp(0, 999_999_999) as u32;
                if secs >= 0 {
                    UNIX_EPOCH + Duration::new(secs as u64, nsec)
                } else {
                    UNIX_EPOCH - Duration::from_secs(secs.unsigned_abs())
                }
            });
            Ok(Some(Item {
                path: owned(ffi::archive_entry_pathname(entry)).unwrap_or_default(),
                kind: ffi::archive_entry_filetype(entry) & ffi::IFMT,
                perm: ffi::archive_entry_perm(entry) & 0o7777,
                mtime,
                symlink: owned(ffi::archive_entry_symlink(entry)),
                hardlink: owned(ffi::archive_entry_hardlink(entry)),
                encrypted: ffi::archive_entry_is_encrypted(entry) != 0,
            }))
        }
    }

    /// The current entry's data, `0` at its end.
    fn read(&mut self, buf: &mut [u8]) -> Result<usize> {
        // SAFETY: `buf` is writable for its length.
        let n = unsafe { ffi::archive_read_data(self.a, buf.as_mut_ptr().cast(), buf.len()) };
        if n < 0 { Err(self.error()) } else { Ok(n as usize) }
    }
}

impl Drop for Reader {
    fn drop(&mut self) {
        // SAFETY: `a` came from archive_read_new and is freed once.
        unsafe { ffi::archive_read_free(self.a) };
    }
}

/// Names that are a single compressed file rather than an archive.
fn bare_compressed(name: &str) -> bool {
    let lower = name.to_ascii_lowercase();
    let compressed =
        [".gz", ".xz", ".zst", ".bz2", ".lz4", ".lzma", ".z"].iter().any(|ext| lower.ends_with(ext));
    compressed && !lower.trim_end_matches(|c| c != '.').trim_end_matches('.').ends_with(".tar")
}

/// The archive's name without its extensions, for the folder it unpacks
/// into ("photos.tar.gz" is "photos").
fn folder_name(archive: &str) -> String {
    let (stem, _) = names::split_ext(archive, false);
    let stem = stem.trim();
    if stem.is_empty() || stem == "." || stem == ".." { "Archive".into() } else { stem.into() }
}

/// An entry name made relative and checked: absolute paths and `..` are
/// refused; empty and `.` parts drop out. `None` is the archive root.
fn safe_path(raw: &[u8], archive: &str) -> Result<Option<PathBuf>> {
    let unsafe_path = || anyhow!("“{archive}” holds an unsafe path: {}", String::from_utf8_lossy(raw));
    if raw.starts_with(b"/") {
        return Err(unsafe_path());
    }
    let mut path = PathBuf::new();
    for part in raw.split(|&b| b == b'/') {
        match part {
            b"" | b"." => {}
            b".." => return Err(unsafe_path()),
            part => path.push(OsStr::from_bytes(part)),
        }
    }
    Ok((!path.as_os_str().is_empty()).then_some(path))
}

/// Creates the folders above `rel` inside `root`, refusing to pass through
/// anything that is not a real folder: a symlink an earlier entry made
/// must never carry a later one outside.
fn make_parents(root: &Path, rel: &Path, archive: &str) -> Result<()> {
    let mut at = root.to_path_buf();
    let parents: Vec<_> = rel.parent().map(|p| p.components().collect()).unwrap_or_default();
    for part in parents {
        at.push(part);
        match std::fs::symlink_metadata(&at) {
            Ok(meta) if meta.is_dir() => {}
            Ok(_) => bail!("“{archive}” holds an unsafe path: {} goes through a link", rel.display()),
            Err(e) if e.kind() == ErrorKind::NotFound => {
                std::fs::create_dir(&at).map_err(|e| sys::io_err(e, &at))?;
            }
            Err(e) => return Err(sys::io_err(e, &at)),
        }
    }
    Ok(())
}

/// Clears the way for a non-folder entry at `path`: a later entry of the
/// same name replaces an earlier file or link (never what a link points
/// to).
fn clear(path: &Path) -> Result<()> {
    match std::fs::symlink_metadata(path) {
        Ok(meta) if meta.is_dir() => bail!("“{}” is both a folder and a file in the archive", name_of(path)?),
        Ok(_) => std::fs::remove_file(path).map_err(|e| sys::io_err(e, path)),
        Err(_) => Ok(()),
    }
}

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

/// Unpacks `archives`, each into `dest` or its own folder. `folder` always
/// makes a folder named after the archive; otherwise ("smart") a single
/// top-level item goes straight in and several get the folder.
pub fn extract(run: &mut Run, archives: &[PathBuf], dest: Option<&Path>, folder: bool) -> Result<()> {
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

/// Writes every entry of `archive` under `root`.
fn unpack(run: &mut Run, archive: &Path, root: &Path, buf: &mut [u8], base: u64, size: u64) -> Result<()> {
    let name = name_of(archive)?.to_owned();
    let mut reader = Reader::open(archive, bare_compressed(&name))?;
    let mut dirs = Vec::new();
    while let Some(item) = reader.next()? {
        run.check()?;
        if item.encrypted {
            return Err(reader.encrypted_error());
        }
        let rel = if reader.is_raw() {
            // A bare compressed file has one entry named "data".
            PathBuf::from(names::split_ext(&name, false).0)
        } else {
            match safe_path(&item.path, &name)? {
                Some(rel) => rel,
                None => continue,
            }
        };
        let target = root.join(&rel);
        make_parents(root, &rel, &name)?;
        run.set_current(&target);
        if let Some(link) = &item.hardlink {
            let Some(source) = safe_path(link, &name)? else { bail!("“{name}” holds a bad link") };
            make_parents(root, &source, &name)?;
            clear(&target)?;
            // linkat without AT_SYMLINK_FOLLOW links a symlink itself.
            std::fs::hard_link(root.join(&source), &target).map_err(|e| sys::io_err(e, &target))?;
            run.file_done();
            continue;
        }
        match item.kind {
            ffi::IFDIR => {
                match std::fs::symlink_metadata(&target) {
                    Ok(meta) if meta.is_dir() => {}
                    Ok(_) => {
                        clear(&target)?;
                        std::fs::create_dir(&target).map_err(|e| sys::io_err(e, &target))?;
                    }
                    Err(_) => std::fs::create_dir(&target).map_err(|e| sys::io_err(e, &target))?,
                }
                dirs.push((target, item.perm, item.mtime));
            }
            ffi::IFLNK => {
                let link = item.symlink.unwrap_or_default();
                clear(&target)?;
                std::os::unix::fs::symlink(OsStr::from_bytes(&link), &target)
                    .map_err(|e| sys::io_err(e, &target))?;
                run.file_done();
            }
            ffi::IFREG => {
                clear(&target)?;
                let mut file = OpenOptions::new()
                    .write(true)
                    .create_new(true)
                    .mode(0o600)
                    .custom_flags(libc::O_NOFOLLOW)
                    .open(&target)
                    .map_err(|e| sys::io_err(e, &target))?;
                loop {
                    run.check()?;
                    let n = reader.read(buf)?;
                    if n == 0 {
                        break;
                    }
                    file.write_all(&buf[..n]).map_err(|e| sys::io_err(e, &target))?;
                    run.bytes = base + reader.position().min(size);
                    run.tick();
                }
                // Owner read always; setuid, setgid and sticky never.
                file.set_permissions(std::fs::Permissions::from_mode(item.perm & 0o777 | 0o400))?;
                if let Some(mtime) = item.mtime {
                    file.set_times(FileTimes::new().set_modified(mtime))?;
                }
                run.file_done();
            }
            // Devices, pipes and sockets are not extracted.
            _ => {}
        }
        if reader.encrypted() {
            return Err(reader.encrypted_error());
        }
    }
    // Folder modes last, children before parents, so read-only folders
    // could still be filled; the owner keeps rwx to manage them.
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

/// An archive open for writing, with one reusable entry.
struct Writer {
    a: *mut ffi::archive,
    entry: *mut ffi::archive_entry,
}

impl Writer {
    fn create(path: &Path, format: Format) -> Result<Writer> {
        let c = cstring(path.as_os_str().as_bytes())?;
        // SAFETY: fresh handles or NULL; Drop frees both.
        let writer = unsafe { Writer { a: ffi::archive_write_new(), entry: ffi::archive_entry_new() } };
        if writer.a.is_null() || writer.entry.is_null() {
            bail!("libarchive is out of memory");
        }
        let a = writer.a;
        // SAFETY: `a` is a valid write handle and the strings are valid C
        // strings.
        let rc = unsafe {
            let rc = match format {
                Format::Zip => ffi::archive_write_set_format_zip(a),
                Format::TarGz => {
                    ffi::archive_write_set_format_pax_restricted(a) | ffi::archive_write_add_filter_gzip(a)
                }
                #[cfg(test)]
                Format::TarXz => {
                    ffi::archive_write_set_format_pax_restricted(a) | ffi::archive_write_add_filter_xz(a)
                }
                #[cfg(test)]
                Format::TarZst => {
                    ffi::archive_write_set_format_pax_restricted(a) | ffi::archive_write_add_filter_zstd(a)
                }
                #[cfg(test)]
                Format::TarBz2 => {
                    ffi::archive_write_set_format_pax_restricted(a) | ffi::archive_write_add_filter_bzip2(a)
                }
                #[cfg(test)]
                Format::SevenZip => ffi::archive_write_set_format_7zip(a),
                #[cfg(test)]
                Format::RawGz => ffi::archive_write_set_format_raw(a) | ffi::archive_write_add_filter_gzip(a),
                #[cfg(test)]
                Format::ZipCrypt => {
                    ffi::archive_write_set_format_zip(a)
                        | ffi::archive_write_set_options(a, c"zip:encryption=zipcrypt".as_ptr())
                        | ffi::archive_write_set_passphrase(a, c"secret".as_ptr())
                }
            };
            if rc == ffi::OK { ffi::archive_write_open_filename(a, c.as_ptr()) } else { rc }
        };
        if rc != ffi::OK {
            return Err(writer.error());
        }
        Ok(writer)
    }

    fn error(&self) -> anyhow::Error {
        // SAFETY: `a` is valid; the string is copied right away.
        let detail = owned(unsafe { ffi::archive_error_string(self.a) })
            .map(|b| String::from_utf8_lossy(&b).into_owned())
            .unwrap_or_else(|| "unknown error".into());
        anyhow!("Cannot write the archive: {detail}")
    }

    /// Starts an entry; files then get exactly `size` bytes of `data`.
    #[allow(clippy::too_many_arguments)]
    fn entry(
        &mut self,
        path: &[u8],
        kind: libc::mode_t,
        perm: u32,
        size: u64,
        mtime: (i64, i64),
        owner: (u32, u32),
        link: Option<&[u8]>,
    ) -> Result<()> {
        let path = cstring(path)?;
        let link = link.map(cstring).transpose()?;
        // SAFETY: `entry` and `a` are valid; strings outlive the calls
        // (libarchive copies them).
        let rc = unsafe {
            let e = ffi::archive_entry_clear(self.entry);
            ffi::archive_entry_copy_pathname(e, path.as_ptr());
            ffi::archive_entry_set_filetype(e, kind as libc::c_uint);
            ffi::archive_entry_set_perm(e, perm & 0o777);
            ffi::archive_entry_set_size(e, if kind == ffi::IFREG { size as i64 } else { 0 });
            ffi::archive_entry_set_mtime(e, mtime.0, mtime.1);
            ffi::archive_entry_set_uid(e, owner.0.into());
            ffi::archive_entry_set_gid(e, owner.1.into());
            if let Some(link) = &link {
                ffi::archive_entry_copy_symlink(e, link.as_ptr());
            }
            ffi::archive_write_header(self.a, e)
        };
        if rc < ffi::WARN { Err(self.error()) } else { Ok(()) }
    }

    /// An entry for the file at `meta`, named `rel` in the archive.
    fn header(&mut self, rel: &Path, meta: &Metadata, link: Option<&Path>) -> Result<()> {
        let kind = if meta.file_type().is_symlink() {
            ffi::IFLNK
        } else if meta.is_dir() {
            ffi::IFDIR
        } else {
            ffi::IFREG
        };
        self.entry(
            rel.as_os_str().as_bytes(),
            kind,
            meta.mode(),
            meta.len(),
            (meta.mtime(), meta.mtime_nsec()),
            (meta.uid(), meta.gid()),
            link.map(|l| l.as_os_str().as_bytes()),
        )
    }

    fn data(&mut self, mut bytes: &[u8]) -> Result<()> {
        while !bytes.is_empty() {
            // SAFETY: `bytes` is readable for its length.
            let n = unsafe { ffi::archive_write_data(self.a, bytes.as_ptr().cast(), bytes.len()) };
            if n <= 0 {
                return Err(self.error());
            }
            bytes = &bytes[n as usize..];
        }
        Ok(())
    }

    fn finish(self) -> Result<()> {
        // SAFETY: `a` is a valid open write handle.
        if unsafe { ffi::archive_write_close(self.a) } != ffi::OK {
            return Err(self.error());
        }
        Ok(())
    }
}

impl Drop for Writer {
    fn drop(&mut self) {
        // SAFETY: both came from their `_new` and are freed once (free on
        // NULL is a no-op for both).
        unsafe {
            ffi::archive_entry_free(self.entry);
            ffi::archive_write_free(self.a);
        }
    }
}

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

/// The archive's file name: `name` with the format's extension.
fn archive_name(name: &str, format: Format) -> String {
    let ext = format.ext();
    if name.to_ascii_lowercase().ends_with(ext) && name.len() > ext.len() {
        name.to_owned()
    } else {
        format!("{name}{ext}")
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
    let mut target = dest.join(&file_name);
    if run.policy == Policy::Skip && std::fs::symlink_metadata(&target).is_ok() {
        return Ok(());
    }
    for path in paths {
        std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
        let (bytes, files) = measure(path);
        run.total_bytes += bytes;
        run.total_files += files;
    }
    run.event("running", Value::Null);
    // Hidden, and ending like the archive so a conflict shows its kind.
    let temp = Temp {
        path: dest.join(format!(".isla-{}-{}-{file_name}", std::process::id(), crate::proto::next_id())),
        keep: false,
    };
    {
        let _locale = Utf8Locale::enter();
        let mut writer = Writer::create(&temp.path, format)?;
        let mut buf = vec![0u8; BUF];
        for path in paths {
            add_tree(run, &mut writer, path, Path::new(name_of(path)?), &temp.path, &mut buf)?;
        }
        writer.finish()?;
    }
    let mut temp = temp;
    let mut replace = false;
    if let Ok(existing) = std::fs::symlink_metadata(&target) {
        match run.decide(&temp.path, &target)? {
            Policy::Skip => return Ok(()),
            Policy::Rename => target = names::keep_both(&dest, &file_name, false),
            Policy::Replace | Policy::Ask => {
                if existing.is_dir() {
                    remove_tree(None, &target)?;
                }
                replace = true;
            }
        }
    }
    if replace {
        std::fs::rename(&temp.path, &target).map_err(|e| sys::io_err(e, &target))?;
    } else {
        rename_noreplace(&temp.path, &target).map_err(|e| sys::io_err(e, &target))?;
    }
    temp.keep = true;
    run.results.push(target.to_string_lossy().into_owned());
    Ok(())
}

/// Adds `path` as `rel`, folders with everything inside; symlinks stay
/// links. `skip` is the archive being written.
fn add_tree(
    run: &mut Run,
    writer: &mut Writer,
    path: &Path,
    rel: &Path,
    skip: &Path,
    buf: &mut [u8],
) -> Result<()> {
    run.check()?;
    if path == skip {
        return Ok(());
    }
    let meta = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
    run.set_current(path);
    let kind = meta.file_type();
    if kind.is_symlink() {
        let link = std::fs::read_link(path).map_err(|e| sys::io_err(e, path))?;
        writer.header(rel, &meta, Some(&link))?;
        // `measure` counted the link's own size; keep the totals even.
        run.add_bytes(meta.len());
        run.file_done();
    } else if kind.is_dir() {
        writer.header(rel, &meta, None)?;
        let mut children = Vec::new();
        for child in std::fs::read_dir(path).map_err(|e| sys::io_err(e, path))? {
            children.push(child?.file_name());
        }
        children.sort();
        for child in children {
            add_tree(run, writer, &path.join(&child), &rel.join(&child), skip, buf)?;
        }
    } else if kind.is_file() {
        let mut file = File::open(path).map_err(|e| sys::io_err(e, path))?;
        writer.header(rel, &meta, None)?;
        // Exactly the size in the header, even if the file changes now.
        let mut left = meta.len();
        while left > 0 {
            run.check()?;
            let want = buf.len().min(left as usize);
            let n = match file.read(&mut buf[..want]) {
                Ok(0) => break,
                Ok(n) => n,
                Err(e) if e.kind() == ErrorKind::Interrupted => continue,
                Err(e) => return Err(sys::io_err(e, path)),
            };
            writer.data(&buf[..n])?;
            left -= n as u64;
            run.add_bytes(n as u64);
        }
        run.file_done();
    } else {
        // Sockets, pipes and devices are not archived.
        run.file_done();
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use std::sync::{Arc, Mutex};

    use super::super::{Outcome, Sink, cancel, register, resolve, run as run_job};
    use super::*;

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
                let mut names: Vec<_> =
                    std::fs::read_dir(p).unwrap().map(|e| e.unwrap().file_name()).collect();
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

    #[test]
    fn round_trips() {
        for format in [Format::Zip, Format::TarGz, Format::TarXz, Format::TarZst, Format::TarBz2] {
            let root = tempfile::tempdir().unwrap();
            let r = root.path();
            let src = tree(r);
            let archive = pack(&[src.clone()], r, None, format);
            assert_eq!(archive, r.join(format!("src{}", format.ext())));
            let out = unpack_to(&archive, &mkdir(r.join("x")), false, Policy::Ask);
            assert_eq!(out.state, "done", "{format:?}: {}", out.error);
            assert_eq!(out.results, vec![r.join("x/src").to_string_lossy()]);
            assert_same(&src, &r.join("x/src"));
            assert!(staging_left(&r.join("x")).is_empty());
            assert!(staging_left(r).is_empty());
        }
    }

    #[test]
    fn seven_zip_reads() {
        // libarchive's 7z writer keeps contents and folders; modes and links
        // are not compared.
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let src = tree(r);
        std::fs::remove_file(src.join("link")).unwrap();
        let archive = pack(&[src], r, Some("seven"), Format::SevenZip);
        let out = unpack_to(&archive, &mkdir(r.join("x")), false, Policy::Ask);
        assert_eq!(out.state, "done", "{}", out.error);
        assert_eq!(std::fs::read_to_string(r.join("x/src/a.txt")).unwrap(), "aaa");
        assert_eq!(std::fs::read_to_string(r.join("x/src/sub/b.txt")).unwrap(), "bb".repeat(5000));
        assert!(r.join("x/src/empty").is_dir());
    }

    #[test]
    fn bare_gzip_file() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        std::fs::write(r.join("notes.txt"), "hello").unwrap();
        let archive = pack(&[r.join("notes.txt")], r, Some("notes.txt"), Format::RawGz);
        assert_eq!(archive, r.join("notes.txt.gz"));
        let out = unpack_to(&archive, &mkdir(r.join("x")), false, Policy::Ask);
        assert_eq!(out.state, "done", "{}", out.error);
        assert_eq!(out.results, vec![r.join("x/notes.txt").to_string_lossy()]);
        assert_eq!(std::fs::read_to_string(r.join("x/notes.txt")).unwrap(), "hello");
    }

    #[test]
    fn smart_and_folder_modes() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let src = tree(r);
        let single = pack(&[src.clone()], r, Some("pack"), Format::Zip);
        let multi = pack(&[src.join("a.txt"), src.join("sub")], r, None, Format::TarGz);
        assert_eq!(multi, r.join("Archive.tar.gz"));
        let x = mkdir(r.join("x"));

        let out = unpack_to(&single, &x, false, Policy::Ask);
        assert_eq!(out.results, vec![x.join("src").to_string_lossy()]);
        let out = unpack_to(&single, &x, true, Policy::Ask);
        assert_eq!(out.results, vec![x.join("pack").to_string_lossy()]);
        assert!(x.join("pack/src/sub/b.txt").exists());
        let out = unpack_to(&multi, &x, false, Policy::Ask);
        assert_eq!(out.results, vec![x.join("Archive").to_string_lossy()]);
        assert_eq!(std::fs::read_to_string(x.join("Archive/a.txt")).unwrap(), "aaa");
        assert!(x.join("Archive/sub/b.txt").exists());
        assert!(staging_left(&x).is_empty());

        // Without `dest`, next to the archive.
        let out = sync("extract", Policy::Ask, |run| extract(run, &[multi.clone()], None, false));
        assert_eq!(out.results, vec![r.join("Archive").to_string_lossy()]);
    }

    #[test]
    fn extract_conflicts() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let src = tree(r);
        let archive = pack(&[src], r, Some("pack"), Format::Zip);
        let x = mkdir(r.join("x"));
        assert_eq!(unpack_to(&archive, &x, false, Policy::Ask).state, "done");
        std::fs::write(x.join("src/a.txt"), "changed").unwrap();
        std::fs::write(x.join("src/mine.txt"), "mine").unwrap();

        let out = unpack_to(&archive, &x, false, Policy::Skip);
        assert_eq!(out.state, "done", "{}", out.error);
        assert!(out.results.is_empty());
        assert_eq!(std::fs::read_to_string(x.join("src/a.txt")).unwrap(), "changed");

        let out = unpack_to(&archive, &x, false, Policy::Rename);
        assert_eq!(out.results, vec![x.join("src (2)").to_string_lossy()]);
        assert_eq!(std::fs::read_to_string(x.join("src (2)/a.txt")).unwrap(), "aaa");

        // Replace merges folders: archived files win, others stay.
        let out = unpack_to(&archive, &x, false, Policy::Replace);
        assert_eq!(out.state, "done", "{}", out.error);
        assert_eq!(std::fs::read_to_string(x.join("src/a.txt")).unwrap(), "aaa");
        assert!(x.join("src/mine.txt").exists());
        assert!(staging_left(&x).is_empty());
    }

    #[test]
    fn extract_ask_waits_for_resolve() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let src = tree(r);
        let archive = pack(&[src], r, Some("pack"), Format::TarGz);
        let x = mkdir(r.join("x"));
        assert_eq!(unpack_to(&archive, &x, false, Policy::Ask).state, "done");
        let job = register();
        let id = job.id;
        let states = Arc::new(Mutex::new(Vec::new()));
        let seen = states.clone();
        let sink: Sink = Arc::new(move |fields: Value| {
            if fields["state"] == "conflict" {
                assert_eq!(fields["kind"], "extract");
                assert_eq!(fields["target"]["name"], "src");
                std::thread::spawn(move || resolve(id, "rename", false).unwrap());
            }
            sys::lock(&seen).push(fields["state"].as_str().unwrap().to_owned());
        });
        let out = run_job(job, "extract", Policy::Ask, sink, |run| extract(run, &[archive], Some(&x), false));
        assert_eq!(out.state, "done", "{}", out.error);
        assert_eq!(out.results, vec![x.join("src (2)").to_string_lossy()]);
        assert!(sys::lock(&states).contains(&"conflict".to_owned()));
    }

    #[test]
    fn cancel_at_conflict_cleans_staging() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let src = tree(r);
        let archive = pack(&[src], r, Some("pack"), Format::Zip);
        let x = mkdir(r.join("x"));
        assert_eq!(unpack_to(&archive, &x, false, Policy::Ask).state, "done");
        let job = register();
        let id = job.id;
        let sink: Sink = Arc::new(move |fields: Value| {
            if fields["state"] == "conflict" {
                // The staging folder holds the whole tree right now.
                cancel(id).unwrap();
            }
        });
        let out = run_job(job, "extract", Policy::Ask, sink, |run| extract(run, &[archive], Some(&x), false));
        assert_eq!(out.state, "cancelled");
        assert!(staging_left(&x).is_empty());
        assert!(!x.join("src (2)").exists());

        // Cancelled before it starts: nothing at all.
        let job = register();
        cancel(job.id).unwrap();
        let archive = r.join("pack.zip");
        let y = mkdir(r.join("y"));
        let out =
            run_job(job, "extract", Policy::Ask, quiet(), |run| extract(run, &[archive], Some(&y), false));
        assert_eq!(out.state, "cancelled");
        assert_eq!(std::fs::read_dir(&y).unwrap().count(), 0);
    }

    #[test]
    fn compress_conflicts() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let src = tree(r);
        std::fs::write(r.join("pack.zip"), "old").unwrap();
        let paths = [src];
        let go = |policy| sync("compress", policy, |run| compress(run, &paths, r, Some("pack"), Format::Zip));

        let out = go(Policy::Skip);
        assert_eq!(out.state, "done", "{}", out.error);
        assert!(out.results.is_empty());
        assert_eq!(std::fs::read_to_string(r.join("pack.zip")).unwrap(), "old");

        let out = go(Policy::Rename);
        assert_eq!(out.results, vec![r.join("pack (2).zip").to_string_lossy()]);

        let out = go(Policy::Replace);
        assert_eq!(out.results, vec![r.join("pack.zip").to_string_lossy()]);
        let x = mkdir(r.join("x"));
        assert_eq!(unpack_to(&r.join("pack.zip"), &x, false, Policy::Ask).state, "done");
        assert_same(&r.join("src"), &x.join("src"));

        // Ask, then cancel at the question: the temp file goes.
        let job = register();
        let id = job.id;
        let sink: Sink = Arc::new(move |fields: Value| {
            if fields["state"] == "conflict" {
                assert_eq!(fields["kind"], "compress");
                cancel(id).unwrap();
            }
        });
        let out = run_job(job, "compress", Policy::Ask, sink, |run| {
            compress(run, &paths, r, Some("pack"), Format::Zip)
        });
        assert_eq!(out.state, "cancelled");
        assert!(staging_left(r).is_empty());
    }

    /// An archive with hand-made entries: (path, kind, link target, data).
    fn crafted(path: &Path, entries: &[(&[u8], libc::mode_t, Option<&[u8]>, &[u8])]) {
        let mut writer = Writer::create(path, Format::TarGz).unwrap();
        for (name, kind, link, data) in entries {
            writer.entry(name, *kind, 0o644, data.len() as u64, (0, 0), (0, 0), *link).unwrap();
            writer.data(data).unwrap();
        }
        writer.finish().unwrap();
    }

    #[test]
    fn traversal_is_refused() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let x = mkdir(r.join("x/y"));
        let abs = r.join("abs.txt");
        for name in [b"../../evil.txt".as_slice(), b"ok/../../../evil.txt", abs.as_os_str().as_bytes()] {
            crafted(
                &r.join("bad.tar.gz"),
                &[(b"fine.txt", ffi::IFREG, None, b"ok"), (name, ffi::IFREG, None, b"evil")],
            );
            let out = unpack_to(&r.join("bad.tar.gz"), &x, false, Policy::Ask);
            assert_eq!(out.state, "failed");
            assert!(out.error.contains("unsafe path"), "{}", out.error);
            assert!(!r.join("evil.txt").exists() && !r.join("x/evil.txt").exists() && !abs.exists());
            assert_eq!(std::fs::read_dir(&x).unwrap().count(), 0, "staging left behind");
        }
    }

    #[test]
    fn symlinks_are_never_followed() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let outside = mkdir(r.join("outside"));
        let x = mkdir(r.join("x"));
        let target = outside.as_os_str().as_bytes();
        crafted(
            &r.join("bad.tar.gz"),
            &[(b"link", ffi::IFLNK, Some(target), b""), (b"link/pwned.txt", ffi::IFREG, None, b"evil")],
        );
        let out = unpack_to(&r.join("bad.tar.gz"), &x, false, Policy::Ask);
        assert_eq!(out.state, "failed");
        assert!(out.error.contains("through a link"), "{}", out.error);
        assert!(!outside.join("pwned.txt").exists());
        assert_eq!(std::fs::read_dir(&x).unwrap().count(), 0);

        // A link then a file of the same name replaces the link, not its
        // target.
        std::fs::write(outside.join("victim.txt"), "safe").unwrap();
        let victim = outside.join("victim.txt");
        crafted(
            &r.join("swap.tar.gz"),
            &[
                (b"v", ffi::IFLNK, Some(victim.as_os_str().as_bytes()), b""),
                (b"v", ffi::IFREG, None, b"evil"),
            ],
        );
        let out = unpack_to(&r.join("swap.tar.gz"), &x, false, Policy::Ask);
        assert_eq!(out.state, "done", "{}", out.error);
        assert_eq!(std::fs::read_to_string(&victim).unwrap(), "safe");
        assert_eq!(std::fs::read_to_string(x.join("v")).unwrap(), "evil");
    }

    #[test]
    fn setuid_is_dropped() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let mut writer = Writer::create(&r.join("s.tar.gz"), Format::TarGz).unwrap();
        writer.entry(b"suid", ffi::IFREG, 0o4755, 1, (0, 0), (0, 0), None).unwrap();
        writer.data(b"x").unwrap();
        writer.finish().unwrap();
        let out = unpack_to(&r.join("s.tar.gz"), &mkdir(r.join("x")), false, Policy::Ask);
        assert_eq!(out.state, "done", "{}", out.error);
        assert_eq!(std::fs::metadata(r.join("x/suid")).unwrap().mode() & 0o7777, 0o755);
    }

    #[test]
    fn encrypted_and_garbage_fail_clearly() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        std::fs::write(r.join("secret.txt"), "hidden").unwrap();
        let archive = pack(&[r.join("secret.txt")], r, Some("locked"), Format::ZipCrypt);
        let x = mkdir(r.join("x"));
        let out = unpack_to(&archive, &x, false, Policy::Ask);
        assert_eq!(out.state, "failed");
        assert!(out.error.contains("password-protected"), "{}", out.error);
        assert_eq!(std::fs::read_dir(&x).unwrap().count(), 0);

        std::fs::write(r.join("fake.zip"), "not an archive at all").unwrap();
        let out = unpack_to(&r.join("fake.zip"), &x, false, Policy::Ask);
        assert_eq!(out.state, "failed");
        assert!(out.error.starts_with("Cannot extract “fake.zip”"), "{}", out.error);
    }

    #[test]
    fn unicode_names_survive() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let dir = mkdir(r.join("Fotos de verão"));
        std::fs::write(dir.join("café ☕.txt"), "x").unwrap();
        for format in [Format::Zip, Format::TarGz] {
            let archive = pack(&[dir.clone()], r, None, format);
            let x = mkdir(r.join(format!("x{}", format.ext())));
            let out = unpack_to(&archive, &x, false, Policy::Ask);
            assert_eq!(out.state, "done", "{}", out.error);
            assert!(x.join("Fotos de verão/café ☕.txt").exists(), "{format:?}");
        }
    }

    #[test]
    fn names() {
        assert_eq!(folder_name("photos.tar.gz"), "photos");
        assert_eq!(folder_name("a.zip"), "a");
        assert_eq!(folder_name("x.tgz"), "x");
        assert_eq!(archive_name("Archive", Format::TarGz), "Archive.tar.gz");
        assert_eq!(archive_name("a.zip", Format::Zip), "a.zip");
        assert!(bare_compressed("notes.txt.gz"));
        assert!(!bare_compressed("src.tar.gz"));
        assert!(!bare_compressed("src.zip"));
    }
}
