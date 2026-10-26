//! The Workshop's URL rules: the only API host the key may go to, and the
//! CDN rule a preview URL must pass before curl ever sees it.

pub const API_HOST: &str = "api.steampowered.com";
const CDN_HOSTS: [&str; 2] = ["images.steamusercontent.com", "steamuserimages-a.akamaihd.net"];

/// `url` is `<scheme>://api.steampowered.com/...`, the only place the key
/// may go.
pub fn api(url: &str, scheme: &str) -> bool {
    host(url, scheme) == Some(API_HOST)
}

/// A preview URL: `<scheme>://` with a Steam CDN host, no userinfo, no
/// port, then a path; printable ASCII only and none of curl's glob
/// characters.
pub fn cdn(url: &str, scheme: &str) -> bool {
    host(url, scheme).is_some_and(|host| CDN_HOSTS.contains(&host))
}

/// The host of a safe `<scheme>://host/path` URL.
fn host<'a>(url: &'a str, scheme: &str) -> Option<&'a str> {
    let safe = url.bytes().all(|b| b.is_ascii_graphic() && !b"[]{}\\\"<>^`|".contains(&b));
    let rest = url.strip_prefix(scheme)?.strip_prefix("://")?;
    let slash = rest.find('/')?;
    safe.then_some(&rest[..slash])
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_steam_cdn_hosts_pass() {
        assert!(cdn("https://images.steamusercontent.com/ugc/1/AB12/", "https"));
        assert!(cdn("https://steamuserimages-a.akamaihd.net/ugc/1/AB/?imw=5", "https"));
        assert!(cdn("http://images.steamusercontent.com/ugc/1/AB/", "http"), "the sandbox's fake");
        assert!(!cdn("http://images.steamusercontent.com/ugc/1/AB/", "https"), "scheme");
        assert!(!cdn("https://images.steamusercontent.com.evil.com/x", "https"));
        assert!(!cdn("https://evil.com/images.steamusercontent.com/x", "https"));
        assert!(!cdn("https://u@images.steamusercontent.com/x", "https"), "userinfo");
        assert!(!cdn("https://images.steamusercontent.com:443/x", "https"), "port");
        assert!(!cdn("https://images.steamusercontent.com", "https"), "no path");
        assert!(!cdn("https://images.steamusercontent.com/x[1-2]", "https"), "curl glob");
        assert!(!cdn("https://images.steamusercontent.com/a b", "https"));
        assert!(!cdn("https://api.steampowered.com/x", "https"));
    }

    #[test]
    fn the_key_goes_only_to_the_api() {
        assert!(api("https://api.steampowered.com/IPublishedFileService/QueryFiles/v1/?key=A", "https"));
        assert!(!api("https://api.steampowered.com.evil.com/x", "https"));
        assert!(!api("https://images.steamusercontent.com/x", "https"));
        assert!(!api("http://api.steampowered.com/x", "https"));
    }
}
