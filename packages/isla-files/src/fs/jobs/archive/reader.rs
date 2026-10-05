//! A safe wrapper over a libarchive read handle: opens any archive (or a
//! bare compressed file), walks its entries and reads their data; failures
//! read as the user sees them, encrypted archives with their own message.

use std::os::unix::ffi::OsStrExt;
use std::path::Path;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use anyhow::{Result, anyhow, bail};

use super::{cstring, ffi, owned};
use crate::fs::jobs::name_of;

/// An archive open for reading.
pub(super) struct Reader {
    a: *mut ffi::archive,
    name: String,
    /// libarchive crashes asking a handle that never opened about
    /// encryption (no format is chosen yet).
    open: bool,
}

/// One entry's header; valid until the next `Reader::next`.
pub(super) struct Item {
    pub(super) path: Vec<u8>,
    pub(super) kind: libc::mode_t,
    pub(super) perm: u32,
    pub(super) mtime: Option<SystemTime>,
    pub(super) symlink: Option<Vec<u8>>,
    pub(super) hardlink: Option<Vec<u8>>,
    pub(super) encrypted: bool,
}

fn looks_encrypted(detail: &str) -> bool {
    let lower = detail.to_ascii_lowercase();
    lower.contains("encrypt") || lower.contains("passphrase") || lower.contains("password")
}

/// The entry's modification time, `None` when the archive has none.
///
/// # Safety
/// `entry` must be a valid entry of an open read handle.
unsafe fn entry_mtime(entry: *mut ffi::archive_entry) -> Option<SystemTime> {
    // SAFETY: the caller guarantees `entry` is valid.
    unsafe {
        (ffi::archive_entry_mtime_is_set(entry) != 0).then(|| {
            let secs = ffi::archive_entry_mtime(entry);
            let nsec = ffi::archive_entry_mtime_nsec(entry).clamp(0, 999_999_999) as u32;
            if secs >= 0 {
                UNIX_EPOCH + Duration::new(secs as u64, nsec)
            } else {
                UNIX_EPOCH - Duration::from_secs(secs.unsigned_abs())
            }
        })
    }
}

impl Reader {
    /// `raw` also accepts a bare compressed file (`notes.txt.gz`) as one
    /// entry; real formats still win when the data is one.
    pub(super) fn open(path: &Path, raw: bool) -> Result<Reader> {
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

    pub(super) fn encrypted_error(&self) -> anyhow::Error {
        anyhow!("“{}” is password-protected; encrypted archives are not supported", self.name)
    }

    pub(super) fn encrypted(&self) -> bool {
        // SAFETY: `a` is a valid read handle with a format chosen.
        self.open && unsafe { ffi::archive_read_has_encrypted_entries(self.a) > 0 }
    }

    pub(super) fn is_raw(&self) -> bool {
        // SAFETY: `a` is a valid read handle.
        unsafe { ffi::archive_format(self.a) & ffi::FORMAT_BASE_MASK == ffi::FORMAT_RAW }
    }

    /// Bytes of the archive file consumed so far.
    pub(super) fn position(&self) -> u64 {
        // SAFETY: `a` is a valid read handle; -1 is the raw input.
        unsafe { ffi::archive_filter_bytes(self.a, -1) }.max(0) as u64
    }

    pub(super) fn next(&mut self) -> Result<Option<Item>> {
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
            let mtime = entry_mtime(entry);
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
    pub(super) fn read(&mut self, buf: &mut [u8]) -> Result<usize> {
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
