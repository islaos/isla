//! The sandbox fence: inside an isla-sandbox the helper touches only the
//! sandbox's own system bus and sockets and watches only its own paths,
//! never the machine's.

/// Whether the system bus may be used: always outside a sandbox; inside
/// one (`ISLA_SANDBOX_OWNED`, its directory) only when
/// `DBUS_SYSTEM_BUS_ADDRESS` is a single `unix:path=` address under that
/// directory.
pub fn system_allowed() -> bool {
    allowed(
        std::env::var("ISLA_SANDBOX_OWNED").ok().as_deref(),
        std::env::var("DBUS_SYSTEM_BUS_ADDRESS").ok().as_deref(),
    )
}

pub(crate) fn allowed(owned: Option<&str>, address: Option<&str>) -> bool {
    let Some(dir) = owned_dir(owned) else { return true };
    address.and_then(socket_path).is_some_and(|path| inside(dir, path))
}

/// The socket a service is reached on: the `var` override, else `default`;
/// inside a sandbox only an override under the sandbox's directory, and
/// None otherwise (never the machine's socket).
pub fn socket(var: &str, default: &str) -> Option<String> {
    let owned = std::env::var("ISLA_SANDBOX_OWNED").ok();
    let over = std::env::var(var).ok();
    pick(owned.as_deref(), over.as_deref(), default)
}

fn pick(owned: Option<&str>, over: Option<&str>, default: &str) -> Option<String> {
    let over = over.filter(|path| !path.is_empty());
    match owned_dir(owned) {
        None => Some(over.unwrap_or(default).to_string()),
        Some(dir) => over.filter(|path| inside(dir, path)).map(str::to_string),
    }
}

/// The sandbox's directory, without a trailing slash; None outside one.
fn owned_dir(owned: Option<&str>) -> Option<&str> {
    owned.map(|d| d.trim_end_matches('/')).filter(|d| !d.is_empty())
}

/// Whether a path of the machine may be watched: anywhere outside a
/// sandbox; inside one only under its directory, so a sandbox never
/// reports the machine's own devices.
pub fn path_allowed(path: &std::path::Path) -> bool {
    path_inside(std::env::var("ISLA_SANDBOX_OWNED").ok().as_deref(), path.to_str())
}

fn path_inside(owned: Option<&str>, path: Option<&str>) -> bool {
    match owned_dir(owned) {
        None => true,
        Some(dir) => path.is_some_and(|path| inside(dir, path)),
    }
}

/// The socket of a single `unix:path=...` address: no `;` list (libdbus
/// tries each in turn, so a later one could be the machine's), no other
/// transport, no other keys beside it.
fn socket_path(address: &str) -> Option<&str> {
    if address.contains(';') {
        return None;
    }
    let rest = address.strip_prefix("unix:")?;
    let mut path = None;
    for pair in rest.split(',') {
        match pair.split_once('=') {
            Some(("path", value)) if path.is_none() && !value.is_empty() => path = Some(value),
            Some(("guid", _)) => {}
            _ => return None,
        }
    }
    path
}

/// `path` lies under `dir`: it starts with `dir/` and has no `..` part.
fn inside(dir: &str, path: &str) -> bool {
    path.strip_prefix(dir).is_some_and(|rest| rest.starts_with('/'))
        && !path.split('/').any(|part| part == "..")
}

#[cfg(test)]
mod tests {
    use super::{allowed, path_inside, pick};

    const DIR: Option<&str> = Some("/tmp/isla-AbC123");

    #[test]
    fn outside_a_sandbox_the_system_bus_is_used() {
        assert!(allowed(None, None));
        assert!(allowed(None, Some("unix:path=/run/dbus/system_bus_socket")));
    }

    #[test]
    fn a_sandbox_uses_only_its_own_bus() {
        assert!(allowed(DIR, Some("unix:path=/tmp/isla-AbC123/r/system_bus_socket")));
        assert!(allowed(Some("/tmp/isla-AbC123/"), Some("unix:path=/tmp/isla-AbC123/r/no_system_bus")));
        assert!(!allowed(DIR, None), "the default bus is the machine's");
        assert!(!allowed(DIR, Some("unix:path=/run/dbus/system_bus_socket")));
        assert!(!allowed(DIR, Some("unix:path=/tmp/isla-AbC1234/r/system_bus_socket")), "another sandbox");
        assert!(!allowed(DIR, Some("unix:path=/tmp/isla-AbC123")), "the directory itself");
    }

    #[test]
    fn a_sandbox_watches_only_its_own_paths() {
        assert!(path_inside(None, Some("/dev")));
        assert!(path_inside(DIR, Some("/tmp/isla-AbC123/dev")));
        assert!(!path_inside(DIR, Some("/dev")), "the machine's cameras");
        assert!(!path_inside(DIR, Some("/tmp/isla-AbC123/../../dev")));
        assert!(!path_inside(DIR, None), "a path that is no string");
    }

    #[test]
    fn parent_parts_never_leave_the_sandbox() {
        assert!(!allowed(DIR, Some("unix:path=/tmp/isla-AbC123/../../run/dbus/system_bus_socket")));
        assert!(!allowed(DIR, Some("unix:path=/tmp/isla-AbC123/r/..")));
    }

    #[test]
    fn only_one_plain_unix_path_address() {
        let list = "unix:path=/tmp/isla-AbC123/r/system_bus_socket;unix:path=/run/dbus/system_bus_socket";
        assert!(!allowed(DIR, Some(list)), "a list may fall back to the machine's bus");
        assert!(!allowed(DIR, Some("tcp:host=localhost,port=1,path=/tmp/isla-AbC123/x")));
        assert!(!allowed(DIR, Some("unix:abstract=/tmp/isla-AbC123/x")));
        assert!(!allowed(DIR, Some("unix:path=/run/x,path=/tmp/isla-AbC123/x")), "two paths");
        assert!(!allowed(DIR, Some("unix:path=")));
        assert!(allowed(DIR, Some("unix:path=/tmp/isla-AbC123/r/system_bus_socket,guid=0123")));
    }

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
}
