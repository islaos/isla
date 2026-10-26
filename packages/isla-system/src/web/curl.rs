//! The curl runner the web areas share: one argv shape, curl's stdin as its
//! config (a header or the URL itself, so no secret reaches argv), and
//! curl's exits as PROTOCOL.md error codes.

use std::ffi::OsString;
use std::io::{Read, Write};
use std::path::Path;
use std::process::{Command, Stdio};

use crate::sandbox::Net;

/// A PROTOCOL.md error code and a message without a key or a URL query.
#[derive(Debug)]
pub struct Fail {
    pub code: &'static str,
    pub message: String,
}

pub fn fail(code: &'static str, message: impl Into<String>) -> Fail {
    Fail { code, message: message.into() }
}

#[derive(Debug)]
pub struct Reply {
    pub status: u16,
    pub content_type: String,
}

/// One transfer: who asks, its limits, and where the body goes.
pub struct Transfer<'a> {
    pub net: &'a Net,
    /// curl's `--user-agent`.
    pub agent: &'a str,
    /// The timeouts and size caps (`--max-time`, `--max-filesize`, ...).
    pub limits: &'a [&'a str],
    /// The site's name in error messages.
    pub site: &'a str,
    pub out: &'a Path,
}

/// The scheme URLs must have: https for the site, http for the fake.
pub fn scheme(net: &Net) -> &'static str {
    if matches!(net, Net::Socket(_)) { "http" } else { "https" }
}

/// curl's argv. `--disable` first: the user's curlrc is never read (a
/// `trace` there would log the key, `location` would follow redirects, an
/// `insecure` would drop TLS checks). No `--location`: redirects are never
/// followed, and `--proto-redir =https` holds even if one were. `url` is
/// None when the URL travels in the stdin config instead.
pub fn argv(transfer: &Transfer, url: Option<&str>) -> Vec<OsString> {
    let mut args: Vec<OsString> = ["--disable", "--silent", "--show-error", "--user-agent", transfer.agent]
        .into_iter()
        .chain(["--config", "-", "--retry", "2", "--retry-max-time", "40"])
        .chain(transfer.limits.iter().copied())
        .map(OsString::from)
        .collect();
    args.push("--proto".into());
    args.push(format!("={}", scheme(transfer.net)).into());
    args.push("--proto-redir".into());
    args.push("=https".into());
    if let Net::Socket(path) = transfer.net {
        args.push("--unix-socket".into());
        args.push(path.into());
    }
    args.extend(["--write-out", "%{http_code} %{content_type}", "--output"].map(OsString::from));
    args.push(transfer.out.into());
    if let Some(url) = url {
        args.push("--url".into());
        args.push(url.into());
    }
    args
}

/// Runs curl once (its own retries aside) with `config` on its stdin.
pub fn run(transfer: &Transfer, url: Option<&str>, config: &str) -> Result<Reply, Fail> {
    let mut cmd = Command::new("curl");
    cmd.args(argv(transfer, url));
    cmd.stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::null());
    let mut child = cmd.spawn().map_err(|error| fail("failed", format!("curl: {error}")))?;
    let mut stdin = child.stdin.take().expect("piped stdin");
    if !config.is_empty() {
        let _ = stdin.write_all(config.as_bytes());
    }
    drop(stdin);
    let mut written = String::new();
    let _ = child.stdout.take().expect("piped stdout").read_to_string(&mut written);
    let status = child.wait().map_err(|error| fail("failed", format!("curl: {error}")))?;
    let site = transfer.site;
    match status.code() {
        Some(0) => {}
        Some(6 | 7) => return Err(fail("offline", format!("could not reach {site}"))),
        Some(28) => return Err(fail("timeout", format!("{site} timed out"))),
        Some(63) => return Err(fail("tooLarge", "over the size cap")),
        code => return Err(fail("failed", format!("curl exit {}", code.unwrap_or(-1)))),
    }
    let (code, content_type) = written.split_once(' ').unwrap_or((&written, ""));
    let status = code.parse().unwrap_or(0);
    let content_type = content_type.split(';').next().unwrap_or("").trim().to_ascii_lowercase();
    Ok(Reply { status, content_type })
}

/// Reads at most `cap` + 1 bytes of `path`: `tooLarge` past `cap`.
pub fn read_capped(path: &Path, cap: u64) -> Result<Vec<u8>, Fail> {
    let file = std::fs::File::open(path).map_err(|error| fail("failed", error.to_string()))?;
    let mut body = Vec::new();
    file.take(cap + 1).read_to_end(&mut body).map_err(|error| fail("failed", error.to_string()))?;
    if body.len() as u64 > cap {
        return Err(fail("tooLarge", format!("over {cap} bytes")));
    }
    Ok(body)
}

#[cfg(test)]
mod tests {
    use super::{Transfer, argv};
    use crate::sandbox::Net;
    use std::path::Path;

    #[test]
    fn the_argv_keeps_its_shape() {
        let net = Net::Socket("/tmp/s.sock".into());
        let limits = ["--max-time", "15"];
        let t = Transfer { net: &net, agent: "isla-x", limits: &limits, site: "x", out: Path::new("/tmp/o") };
        let args: Vec<String> =
            argv(&t, Some("http://x/y")).iter().map(|a| a.to_string_lossy().into()).collect();
        let want = "--disable --silent --show-error --user-agent isla-x --config - --retry 2 \
                    --retry-max-time 40 --max-time 15 --proto =http --proto-redir =https \
                    --unix-socket /tmp/s.sock --write-out %{http_code} %{content_type} --output /tmp/o \
                    --url http://x/y";
        assert_eq!(args.join(" "), want);
        // curl only skips the curlrc when --disable is the very first argument.
        assert_eq!(args[0], "--disable");
        assert!(!argv(&t, None).iter().any(|a| a == "--url"));
    }
}
