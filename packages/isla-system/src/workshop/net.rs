//! The Workshop's transfers: every URL (the key inside the API's) on curl's
//! stdin config, never argv; only the API host or a Steam CDN host; HTTP
//! statuses as error codes.

use std::path::Path;

use super::url;
use crate::sandbox::Net;
use crate::web::curl::{self, Fail, Reply, Transfer, fail, scheme};

/// The reply's cap, as curl's `--max-filesize` (both searches and thumbs).
pub const CAP: u64 = 2 * 1024 * 1024;
const LIMITS: [&str; 6] = ["--connect-timeout", "10", "--max-time", "15", "--max-filesize", "2097152"];

fn transfer<'a>(net: &'a Net, out: &'a Path) -> Transfer<'a> {
    Transfer { net, agent: "isla-workshop", limits: &LIMITS, site: "Steam", out }
}

/// GETs `url` into `out`. The URL must be the API's or a CDN's (checked
/// again here); it goes to curl as `url = "..."` on stdin, so the key in
/// the API's query never reaches argv. The rules leave no `"`, `\` or
/// newline to quote.
pub fn get(net: &Net, url: &str, out: &Path) -> Result<Reply, Fail> {
    let scheme = scheme(net);
    if !url::api(url, scheme) && !url::cdn(url, scheme) {
        return Err(fail("invalid", "not a Steam URL"));
    }
    curl::run(&transfer(net, out), None, &format!("url = \"{url}\"\n"))
}

/// 200 passes; Steam answers 403 for a bad key.
pub fn status(reply: &Reply) -> Result<(), Fail> {
    match reply.status {
        200 => Ok(()),
        401 | 403 => Err(fail("key", "Steam refused the API key")),
        429 => Err(fail("busy", "Steam is rate limiting")),
        other => Err(fail("failed", format!("HTTP {other}"))),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn no_argv_element_holds_the_key_or_the_url() {
        for net in [Net::Real, Net::Socket("/tmp/isla-x/r/steam.sock".into())] {
            let args = curl::argv(&transfer(&net, Path::new("/tmp/o.part")), None);
            for arg in &args {
                let arg = arg.to_string_lossy();
                assert!(!arg.contains("key=") && !arg.contains("://"), "{arg}");
            }
            assert!(args.iter().any(|a| a == "isla-workshop"));
            assert!(!args.iter().any(|a| a == "--location" || a == "-L"));
        }
    }

    #[test]
    fn a_bad_key_is_403_too() {
        let reply = |status| Reply { status, content_type: String::new() };
        assert!(status(&reply(200)).is_ok());
        assert_eq!(status(&reply(403)).unwrap_err().code, "key");
        assert_eq!(status(&reply(401)).unwrap_err().code, "key");
        assert_eq!(status(&reply(429)).unwrap_err().code, "busy");
        assert_eq!(status(&reply(302)).unwrap_err().code, "failed");
    }

    #[test]
    fn foreign_urls_never_reach_curl() {
        let out = Path::new("/nonexistent/x.part");
        assert_eq!(get(&Net::Real, "https://evil.com/?key=A", out).unwrap_err().code, "invalid");
        assert_eq!(
            get(&Net::Real, "https://images.steamusercontent.com/a\"b", out).unwrap_err().code,
            "invalid"
        );
    }
}
