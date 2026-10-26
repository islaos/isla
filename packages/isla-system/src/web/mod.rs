//! What the web areas (Wallhaven, the Workshop) share: the curl runner, the
//! id map, the keyring, the thumbnail queue and cache, the query encoding.

pub mod curl;
pub mod ids;
pub mod keyring;
pub mod thumbs;

use std::os::unix::fs::{DirBuilderExt, PermissionsExt};
use std::path::{Path, PathBuf};

use crate::sandbox;
use curl::{Fail, fail};

/// `$XDG_CACHE_HOME/isla/<name>` (else `$HOME/.cache/isla/<name>`); inside
/// a sandbox (which shares `$HOME`) only a cache under it.
pub fn cache_home(name: &str) -> Option<PathBuf> {
    std::env::var("XDG_CACHE_HOME")
        .ok()
        .map(PathBuf::from)
        .filter(|dir| dir.is_absolute())
        .or_else(|| {
            std::env::var("HOME")
                .ok()
                .filter(|home| home.starts_with('/'))
                .map(|home| Path::new(&home).join(".cache"))
        })
        .map(|dir| dir.join("isla").join(name))
        .filter(|dir| sandbox::path_allowed(dir))
}

/// The cache directory, created mode 0700.
pub fn private_dir(dir: Option<&Path>) -> Result<&Path, Fail> {
    let dir = dir.ok_or_else(|| fail("failed", "no cache directory"))?;
    let made = std::fs::DirBuilder::new().recursive(true).mode(0o700).create(dir);
    made.and_then(|()| std::fs::set_permissions(dir, std::fs::Permissions::from_mode(0o700)))
        .map_err(|error| fail("failed", format!("cache directory: {error}")))?;
    Ok(dir)
}

/// RFC 3986 percent-encoding: unreserved characters kept, every other byte
/// as `%XX`.
pub fn encode(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    for b in text.bytes() {
        if b.is_ascii_alphanumeric() || b"-._~".contains(&b) {
            out.push(b as char);
        } else {
            out.push_str(&format!("%{b:02X}"));
        }
    }
    out
}
