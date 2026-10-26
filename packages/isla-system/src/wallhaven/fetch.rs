//! Wallhaven's transfers: limits per kind, the key on curl's stdin only
//! for the API, HTTP statuses as error codes, and the image checks
//! (content type, magic bytes, size).

use std::io::Read;
use std::path::Path;

use crate::sandbox::Net;
use crate::web::curl::{self, Transfer};
pub use crate::web::curl::{Fail, Reply, fail, scheme};

/// The full image's cap, also checked after the fact (chunked replies
/// carry no Content-Length for curl's `--max-filesize`).
pub const FULL_CAP: u64 = 50 * 1024 * 1024;

#[derive(Clone, Copy)]
pub enum Kind {
    Search,
    Thumb,
    Full,
}

fn limits(kind: Kind) -> &'static [&'static str] {
    match kind {
        Kind::Search | Kind::Thumb => {
            &["--connect-timeout", "10", "--max-time", "15", "--max-filesize", "2097152"]
        }
        Kind::Full => &[
            "--connect-timeout",
            "15",
            "--speed-limit",
            "1024",
            "--speed-time",
            "15",
            "--max-time",
            "600",
            "--max-filesize",
            "52428800",
        ],
    }
}

/// Runs curl once (its own retries aside) for `url`, the body into `out`.
/// No redirects: every URL is pinned to a wallhaven.cc host, so a 3xx ends
/// as `failed` in `status()` and cannot carry the key, or a fetch, away.
/// `key` goes to curl's stdin as a `--config -` header, never argv, and
/// only to the API (`wallhaven.cc/api/`): with any other URL it is dropped.
pub fn run(net: &Net, kind: Kind, url: &str, out: &Path, key: Option<&str>) -> Result<Reply, Fail> {
    let key = key.filter(|_| api(url, scheme(net)));
    // The key is ^[A-Za-z0-9]+$: nothing to quote.
    let config = key.map(|key| format!("header = \"X-API-Key: {key}\"\n")).unwrap_or_default();
    let transfer = Transfer { net, agent: "isla-wallhaven", limits: limits(kind), site: "wallhaven.cc", out };
    curl::run(&transfer, Some(url), &config)
}

/// The HTTP statuses every transfer shares: 200 passes.
pub fn status(reply: &Reply) -> Result<(), Fail> {
    match reply.status {
        200 => Ok(()),
        401 => Err(fail("key", "wallhaven.cc refused the API key")),
        429 => Err(fail("busy", "wallhaven.cc is rate limiting")),
        other => Err(fail("failed", format!("HTTP {other}"))),
    }
}

/// `url` is Wallhaven's API: `<scheme>://wallhaven.cc/api/...`, the only
/// place the key may go (never the image hosts or another path).
fn api(url: &str, scheme: &str) -> bool {
    url.strip_prefix(scheme).and_then(|rest| rest.strip_prefix("://wallhaven.cc/api/")).is_some()
}

/// The extension an image's first bytes call for: JPEG, PNG or WEBP.
pub fn magic(head: &[u8]) -> Option<&'static str> {
    if head.starts_with(&[0xFF, 0xD8, 0xFF]) {
        Some("jpg")
    } else if head.starts_with(&[0x89, b'P', b'N', b'G', 0x0D, 0x0A, 0x1A, 0x0A]) {
        Some("png")
    } else if head.len() >= 12 && head.starts_with(b"RIFF") && &head[8..12] == b"WEBP" {
        Some("webp")
    } else {
        None
    }
}

/// Checks an image transfer that ended in `part`: status, content type,
/// size, magic. The extension on success.
pub fn image(reply: &Reply, part: &Path, cap: u64) -> Result<&'static str, Fail> {
    status(reply)?;
    if !matches!(reply.content_type.as_str(), "image/jpeg" | "image/png" | "image/webp") {
        return Err(fail("notImage", format!("content type {}", reply.content_type)));
    }
    let mut file = std::fs::File::open(part).map_err(|error| fail("failed", error.to_string()))?;
    let size = file.metadata().map_err(|error| fail("failed", error.to_string()))?.len();
    if size > cap {
        return Err(fail("tooLarge", format!("{size} bytes")));
    }
    let mut head = [0u8; 12];
    let mut got = 0;
    while got < head.len() {
        match file.read(&mut head[got..]) {
            Ok(0) | Err(_) => break,
            Ok(n) => got += n,
        }
    }
    magic(&head[..got]).ok_or_else(|| fail("notImage", "not a JPEG, PNG or WEBP"))
}

#[cfg(test)]
mod tests {
    use super::{api, magic};

    #[test]
    fn the_key_goes_only_to_the_api() {
        assert!(api("https://wallhaven.cc/api/v1/search?q=x", "https"));
        assert!(!api("https://w.wallhaven.cc/full/xe/wallhaven-xekg7z.png", "https"));
        assert!(!api("https://th.wallhaven.cc/lg/xe/xekg7z.jpg", "https"));
        assert!(!api("https://wallhaven.cc/w/xekg7z", "https"), "another path");
        assert!(!api("https://wallhaven.cc.evil.com/api/v1/search", "https"));
        assert!(!api("https://wallhaven.cc@evil.com/api/", "https"));
        assert!(!api("http://wallhaven.cc/api/v1/search", "https"), "another scheme");
        assert!(api("http://wallhaven.cc/api/v1/search", "http"), "the sandbox's fake");
    }

    #[test]
    fn knows_images_by_their_first_bytes() {
        assert_eq!(magic(&[0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10]), Some("jpg"));
        assert_eq!(magic(b"\x89PNG\r\n\x1a\n\0\0\0\rIHDR"), Some("png"));
        assert_eq!(magic(b"RIFF\x24\0\0\0WEBPVP8 "), Some("webp"));
        assert_eq!(magic(b"RIFF\x24\0\0\0WAVEfmt "), None, "another RIFF");
        assert_eq!(magic(b"RIFF\x24\0\0\0WEB"), None, "cut short");
        assert_eq!(magic(b"<!DOCTYPE html>"), None);
        assert_eq!(magic(b"\x89PNG\r\n"), None);
        assert_eq!(magic(&[0xFF, 0xD8]), None);
        assert_eq!(magic(b""), None);
    }
}
