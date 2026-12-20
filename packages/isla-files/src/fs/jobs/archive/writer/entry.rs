// Writing an entry: its header from metadata or by hand.

use super::*;

impl Writer {
    /// Starts an entry; files then get exactly `size` bytes of `data`.
    #[allow(clippy::too_many_arguments)]
    pub(in super::super) fn entry(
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
    pub(in super::super) fn header(
        &mut self,
        rel: &Path,
        meta: &Metadata,
        link: Option<&Path>,
    ) -> Result<()> {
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
}
