//! A safe wrapper over a libarchive write handle: creates an archive in a
//! `Format`, writes entry headers (from metadata or by hand) and their data.

use std::fs::Metadata;
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::MetadataExt;
use std::path::Path;

use anyhow::{Result, anyhow, bail};

use super::{Format, cstring, ffi, owned};

/// An archive open for writing, with one reusable entry.
pub(super) struct Writer {
    a: *mut ffi::archive,
    entry: *mut ffi::archive_entry,
}

/// Sets the container and filters of `format` on a fresh write handle.
///
/// # Safety
/// `a` must be a valid write handle that is not open yet.
unsafe fn set_format(a: *mut ffi::archive, format: Format) -> libc::c_int {
    // SAFETY: the caller guarantees `a`; the option strings are valid C
    // strings.
    unsafe {
        match format {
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
        }
    }
}

impl Writer {
    pub(super) fn create(path: &Path, format: Format) -> Result<Writer> {
        let c = cstring(path.as_os_str().as_bytes())?;
        // SAFETY: fresh handles or NULL; Drop frees both.
        let writer = unsafe { Writer { a: ffi::archive_write_new(), entry: ffi::archive_entry_new() } };
        if writer.a.is_null() || writer.entry.is_null() {
            bail!("libarchive is out of memory");
        }
        let a = writer.a;
        // SAFETY: `a` is a valid write handle and `c` a valid C string.
        let rc = unsafe {
            let rc = set_format(a, format);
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

    pub(super) fn data(&mut self, mut bytes: &[u8]) -> Result<()> {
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

    pub(super) fn finish(self) -> Result<()> {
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

mod entry;
