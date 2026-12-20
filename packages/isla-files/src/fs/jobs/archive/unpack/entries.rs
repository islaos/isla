// Writing an archive's entries: files, their data and links.

use super::*;

impl Unpacker<'_> {
    pub(super) fn write_entry(
        &mut self,
        run: &mut Run,
        item: Item,
        target: PathBuf,
        buf: &mut [u8],
    ) -> Result<()> {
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
