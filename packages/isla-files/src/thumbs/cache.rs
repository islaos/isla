//! Thumbnail cache naming (GLib-style `file://` URI, md5 file names) and
//! validation of cached PNGs by their `Thumb::MTime`.

use std::io::BufReader;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

use md5::{Digest, Md5};

/// `file://` URI of `path` escaped like GLib's `g_filename_to_uri`, which
/// is what the thumbnail spec hashes: ASCII letters, digits and
/// `!$&'()*+,-./:=@_~` stay, everything else becomes `%XX` (upper case).
pub fn uri_for(path: &Path) -> String {
    use std::os::unix::ffi::OsStrExt;
    let mut uri = String::from("file://");
    for &b in path.as_os_str().as_bytes() {
        let keep = b.is_ascii_alphanumeric() || b"!$&'()*+,-./:=@_~".contains(&b);
        if keep {
            uri.push(b as char);
        } else {
            uri.push_str(&format!("%{b:02X}"));
        }
    }
    uri
}

pub(super) fn cache_root() -> PathBuf {
    std::env::var_os("XDG_CACHE_HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| crate::entry::home().join(".cache"))
        .join("thumbnails")
}

/// Where the thumbnail of `path` at `size` (`normal`, `large`, `x-large`,
/// `xx-large`) lives, whether or not it exists.
pub(super) fn thumb_path(path: &Path, size: &str) -> PathBuf {
    thumb_path_in(&cache_root(), path, size)
}

pub(super) fn thumb_path_in(root: &Path, path: &Path, size: &str) -> PathBuf {
    root.join(size).join(format!("{}.png", md5_hex(&uri_for(path))))
}

pub(super) fn md5_hex(text: &str) -> String {
    Md5::digest(text.as_bytes()).iter().map(|b| format!("{b:02x}")).collect()
}

/// The cached `large` thumbnail of `path` if it is at least as new as the
/// file (`mtime`). Cheap enough for listings: one stat, no PNG read.
pub fn cached(path: &Path, mtime: i64) -> Option<String> {
    let thumb = thumb_path(path, "large");
    let meta = std::fs::metadata(&thumb).ok()?;
    if meta.mtime() >= mtime { thumb.to_str().map(str::to_owned) } else { None }
}

/// A thumbnail stays valid while its `Thumb::MTime` matches the file; a
/// thumbnail without one (some writers skip it) counts if it is newer.
pub(super) fn is_valid(thumb: &Path, mtime: i64) -> bool {
    let Ok(meta) = std::fs::metadata(thumb) else { return false };
    match text_mtime(thumb) {
        Some(stored) => stored == mtime,
        None => meta.mtime() >= mtime,
    }
}

/// `Thumb::MTime` of a thumbnail PNG. Writers put their tEXt chunks before
/// the image data, so reading the header is enough.
pub(super) fn text_mtime(png_path: &Path) -> Option<i64> {
    text_of(png_path, "Thumb::MTime")?.trim().parse().ok()
}

pub(super) fn text_of(png_path: &Path, key: &str) -> Option<String> {
    let file = std::fs::File::open(png_path).ok()?;
    let reader = png::Decoder::new(BufReader::new(file)).read_info().ok()?;
    let info = reader.info();
    info.uncompressed_latin1_text.iter().find(|t| t.keyword == key).map(|t| t.text.clone())
}
