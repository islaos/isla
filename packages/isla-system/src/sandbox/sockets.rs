//! Where a service is reached inside and outside a sandbox: its Unix socket
//! and the fake web sites.

use super::{inside, owned_dir};

/// The socket a service is reached on: the `var` override, else `default`;
/// inside a sandbox only an override under the sandbox's directory, and
/// None otherwise (never the machine's socket).
pub fn socket(var: &str, default: &str) -> Option<String> {
    let owned = std::env::var("ISLA_SANDBOX_OWNED").ok();
    let over = std::env::var(var).ok();
    pick(owned.as_deref(), over.as_deref(), default)
}

pub(super) fn pick(owned: Option<&str>, over: Option<&str>, default: &str) -> Option<String> {
    let over = over.filter(|path| !path.is_empty());
    match owned_dir(owned) {
        None => Some(over.unwrap_or(default).to_string()),
        Some(dir) => over.filter(|path| inside(dir, path)).map(str::to_string),
    }
}

/// Where a web service is reached: the real site, a fake on a Unix socket,
/// or nowhere (a sandbox without its own fake).
#[derive(Clone, Debug, PartialEq)]
pub enum Net {
    Real,
    Socket(String),
    Off,
}

/// The fake socket in `var`, with no default outside: outside a sandbox the
/// variable is ignored and the real site is used; inside one only a socket
/// under the sandbox's directory, else Off (never the real site).
pub fn fake_socket(var: &str) -> Net {
    let owned = std::env::var("ISLA_SANDBOX_OWNED").ok();
    let over = std::env::var(var).ok();
    net(owned.as_deref(), over.as_deref())
}

fn net(owned: Option<&str>, over: Option<&str>) -> Net {
    let Some(dir) = owned_dir(owned) else { return Net::Real };
    match over.filter(|path| !path.is_empty() && inside(dir, path)) {
        Some(path) => Net::Socket(path.to_string()),
        None => Net::Off,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const DIR: Option<&str> = Some("/tmp/isla-AbC123");

    #[test]
    fn a_sandbox_reaches_only_its_own_sockets() {
        let default = "/var/run/tailscale/tailscaled.sock";
        assert_eq!(pick(None, None, default).as_deref(), Some(default));
        assert_eq!(pick(None, Some("/tmp/ts.sock"), default).as_deref(), Some("/tmp/ts.sock"));
        assert_eq!(pick(DIR, None, default), None, "never the machine's socket");
        assert_eq!(pick(DIR, Some("/run/ts.sock"), default), None);
        assert_eq!(pick(DIR, Some("/tmp/isla-AbC123/../ts.sock"), default), None);
        let own = "/tmp/isla-AbC123/r/ts.sock";
        assert_eq!(pick(DIR, Some(own), default).as_deref(), Some(own));
    }

    #[test]
    fn a_fake_site_is_used_only_inside_its_sandbox() {
        assert_eq!(net(None, None), Net::Real);
        assert_eq!(net(None, Some("/tmp/wh.sock")), Net::Real, "the variable is ignored outside");
        assert_eq!(net(DIR, None), Net::Off, "never the real site from a sandbox");
        assert_eq!(net(DIR, Some("")), Net::Off);
        assert_eq!(net(DIR, Some("/tmp/wh.sock")), Net::Off);
        assert_eq!(net(DIR, Some("/tmp/isla-AbC123/r/../../wh.sock")), Net::Off);
        let own = "/tmp/isla-AbC123/r/wallhaven.sock";
        assert_eq!(net(DIR, Some(own)), Net::Socket(own.to_string()));
    }
}
