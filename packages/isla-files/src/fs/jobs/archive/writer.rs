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

    /// Starts an entry; files then get exactly `size` bytes of `data`.
    #[allow(clippy::too_many_arguments)]
    pub(super) fn entry(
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
    pub(super) fn header(&mut self, rel: &Path, meta: &Metadata, link: Option<&Path>) -> Result<()> {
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
