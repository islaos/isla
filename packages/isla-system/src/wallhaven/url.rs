//! Wallhaven's URL rule (only wallhaven.cc hosts reach curl), the query's
//! percent-encoding and the wallpaper id's shape.

/// A wallpaper id: ^[a-z0-9]{1,16}$.
pub fn valid_id(id: &str) -> bool {
    (1..=16).contains(&id.len()) && id.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit())
}

/// `url` is `<scheme>://` with host `wallhaven.cc` or `*.wallhaven.cc`, no
/// userinfo, no port, then a path; printable ASCII only and none of curl's
/// glob characters.
pub fn allowed(url: &str, scheme: &str) -> bool {
    let safe = url.bytes().all(|b| b.is_ascii_graphic() && !b"[]{}\\\"<>^`|".contains(&b));
    let Some(rest) = url.strip_prefix(scheme).and_then(|rest| rest.strip_prefix("://")) else {
        return false;
    };
    let Some(slash) = rest.find('/') else { return false };
    let host = &rest[..slash];
    safe && wallhaven_host(host)
}

fn wallhaven_host(host: &str) -> bool {
    let labels_ok = host.split('.').all(|label| {
        !label.is_empty() && label.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-')
    });
    labels_ok && (host == "wallhaven.cc" || host.ends_with(".wallhaven.cc"))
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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_wallhaven_hosts_pass() {
        assert!(allowed("https://w.wallhaven.cc/full/xe/wallhaven-xekg7z.png", "https"));
        assert!(allowed("https://th.wallhaven.cc/lg/xe/xekg7z.jpg", "https"));
        assert!(allowed("https://wallhaven.cc/api/v1/search?q=a", "https"));
        assert!(allowed("http://w.wallhaven.cc/full/xe/wallhaven-xekg7z.png", "http"));
        assert!(!allowed("http://w.wallhaven.cc/full/x.png", "https"), "scheme");
        assert!(!allowed("https://evil.com/wallhaven.cc", "https"));
        assert!(!allowed("https://wallhaven.cc.evil.com/x.png", "https"));
        assert!(!allowed("https://evilwallhaven.cc/x.png", "https"));
        assert!(!allowed("https://user@w.wallhaven.cc/x.png", "https"), "userinfo");
        assert!(!allowed("https://evil.com@w.wallhaven.cc/x.png", "https"));
        assert!(!allowed("https://w.wallhaven.cc:8443/x.png", "https"), "port");
        assert!(!allowed("https://w.wallhaven.cc", "https"), "no path");
        assert!(!allowed("https://w..wallhaven.cc/x", "https"));
        assert!(!allowed("https://W.Wallhaven.cc/x", "https"));
        assert!(!allowed("https://w.wallhaven.cc/x[1-9].png", "https"), "curl glob");
        assert!(!allowed("https://w.wallhaven.cc/x y.png", "https"));
    }

    #[test]
    fn ids_are_short_lowercase_words() {
        assert!(valid_id("xekg7z"));
        assert!(!valid_id(""));
        assert!(!valid_id("XEKG7Z"));
        assert!(!valid_id("../etc"));
        assert!(!valid_id("a234567890123456b"));
    }

    #[test]
    fn encodes_all_but_unreserved() {
        assert_eq!(encode("ocean sky"), "ocean%20sky");
        assert_eq!(encode("a-b_c.d~e"), "a-b_c.d~e");
        assert_eq!(encode("&page=2#x"), "%26page%3D2%23x");
        assert_eq!(encode("é"), "%C3%A9");
    }
}
