//! The curl runner: argv per kind of transfer, the key on curl's stdin,
//! curl's exits and HTTP statuses as error codes, and the image checks
//! (content type, magic bytes, size).

use std::io::{Read, Write};
use std::path::Path;
use std::process::{Command, Stdio};

use crate::sandbox::Net;

/// The full image's cap, also checked after the fact (chunked replies
/// carry no Content-Length for curl's `--max-filesize`).
pub const FULL_CAP: u64 = 50 * 1024 * 1024;

/// A PROTOCOL.md error code and a message without the key.
#[derive(Debug)]
pub struct Fail {
    pub code: &'static str,
    pub message: String,
}

pub fn fail(code: &'static str, message: impl Into<String>) -> Fail {
    Fail { code, message: message.into() }
}

#[derive(Clone, Copy)]
pub enum Kind {
    Search,
    Thumb,
    Full,
}

pub struct Reply {
    pub status: u16,
    pub content_type: String,
}

/// No `--location`: every URL is pinned to a wallhaven.cc host (the API's,
/// and the image URLs the API gives), so a 3xx is never followed and ends
/// as `failed` in `status()`; a redirect cannot carry the key, or a fetch,
/// to another host.
const COMMON: [&str; 9] = [
    "--silent",
    "--show-error",
    "--user-agent",
    "isla-wallhaven",
    "--config",
    "-",
    "--retry",
    "2",
    "--retry-max-time",
];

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

/// The scheme URLs must have: https for the site, http for the fake.
pub fn scheme(net: &Net) -> &'static str {
    if matches!(net, Net::Socket(_)) { "http" } else { "https" }
}

/// Runs curl once (its own retries aside) for `url`, the body into `out`.
/// `key` goes to curl's stdin as a `--config -` header, never argv, and
/// only to the API (`wallhaven.cc/api/`): with any other URL it is dropped.
pub fn run(net: &Net, kind: Kind, url: &str, out: &Path, key: Option<&str>) -> Result<Reply, Fail> {
    let key = key.filter(|_| api(url, scheme(net)));
    let proto = format!("={}", scheme(net));
    let mut cmd = Command::new("curl");
    cmd.args(COMMON).arg("40").args(limits(kind));
    cmd.args(["--proto", &proto]);
    if let Net::Socket(path) = net {
        cmd.arg("--unix-socket").arg(path);
    }
    cmd.args(["--write-out", "%{http_code} %{content_type}", "--output"]).arg(out).arg("--url").arg(url);
    cmd.stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::null());
    let mut child = cmd.spawn().map_err(|error| fail("failed", format!("curl: {error}")))?;
    let mut stdin = child.stdin.take().expect("piped stdin");
    if let Some(key) = key {
        // The key is ^[A-Za-z0-9]+$: nothing to quote.
        let _ = stdin.write_all(format!("header = \"X-API-Key: {key}\"\n").as_bytes());
    }
    drop(stdin);
    let mut written = String::new();
    let _ = child.stdout.take().expect("piped stdout").read_to_string(&mut written);
    let status = child.wait().map_err(|error| fail("failed", format!("curl: {error}")))?;
    match status.code() {
        Some(0) => {}
        Some(6 | 7) => return Err(fail("offline", "could not reach wallhaven.cc")),
        Some(28) => return Err(fail("timeout", "wallhaven.cc timed out")),
        Some(63) => return Err(fail("tooLarge", "over the size cap")),
        code => return Err(fail("failed", format!("curl exit {}", code.unwrap_or(-1)))),
    }
    let (code, content_type) = written.split_once(' ').unwrap_or((&written, ""));
    let status = code.parse().unwrap_or(0);
    let content_type = content_type.split(';').next().unwrap_or("").trim().to_ascii_lowercase();
    Ok(Reply { status, content_type })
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
