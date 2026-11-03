//! Drive paths, `drive:<remote>` or `drive:<remote>/<path>`: parsing, the
//! rclone target they name, and the refusal of commands that only take
//! local paths.

use std::fmt;

use anyhow::{Result, bail};

const SCHEME: &str = "drive:";

/// Whether `path` is a Drive path.
pub fn is_drive(path: &str) -> bool {
    path.starts_with(SCHEME)
}

/// Fails for a Drive path, in commands that only work on local files.
pub fn refuse(path: &str) -> Result<()> {
    if is_drive(path) {
        bail!("not available on Google Drive: {path}");
    }
    Ok(())
}

/// An account (rclone remote) and a path inside it, "" for its root.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DrivePath {
    pub remote: String,
    pub path: String,
}

impl DrivePath {
    pub fn new(remote: &str, path: &str) -> DrivePath {
        let path = path.split('/').filter(|part| !part.is_empty()).collect::<Vec<_>>().join("/");
        DrivePath { remote: remote.to_owned(), path }
    }

    pub fn parse(text: &str) -> Result<DrivePath> {
        let Some(rest) = text.strip_prefix(SCHEME) else { bail!("not a Drive path: {text}") };
        let (remote, path) = rest.split_once('/').unwrap_or((rest, ""));
        if !valid_remote(remote) {
            bail!("not a Drive path: {text}");
        }
        if path.split('/').any(|part| part == "." || part == "..") {
            bail!("not a Drive path: {text}");
        }
        Ok(DrivePath::new(remote, path))
    }

    /// What rclone calls it: `<remote>:<path>`.
    pub fn target(&self) -> String {
        format!("{}:{}", self.remote, self.path)
    }

    pub fn join(&self, name: &str) -> DrivePath {
        DrivePath::new(&self.remote, &format!("{}/{name}", self.path))
    }

    /// The last part of the path, "" for the root.
    pub fn name(&self) -> &str {
        self.path.rsplit('/').next().unwrap_or_default()
    }

    /// The folder holding this one; the root's is itself.
    pub fn parent(&self) -> DrivePath {
        let parent = self.path.rsplit_once('/').map_or("", |(parent, _)| parent);
        DrivePath::new(&self.remote, parent)
    }
}

/// A remote name rclone accepts as one (no `:` or `/`, not empty).
pub fn valid_remote(remote: &str) -> bool {
    !remote.is_empty() && !remote.contains([':', '/']) && !remote.starts_with(['-', ' '])
}

impl fmt::Display for DrivePath {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        if self.path.is_empty() {
            write!(f, "{SCHEME}{}", self.remote)
        } else {
            write!(f, "{SCHEME}{}/{}", self.remote, self.path)
        }
    }
}
