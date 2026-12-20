// The archive being written: adding trees, links, folders and files.

use super::*;

/// The archive being written; `skip` is its own temp file, never added.
pub(super) struct Packer<'a> {
    pub(super) writer: Writer,
    pub(super) skip: &'a Path,
    pub(super) buf: Vec<u8>,
}

impl Packer<'_> {
    /// Adds `path` as `rel`, folders with everything inside; symlinks stay
    /// links.
    pub(super) fn add_tree(&mut self, run: &mut Run, path: &Path, rel: &Path) -> Result<()> {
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
