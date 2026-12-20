//! Which helper a process may use: the real one, a sandbox's fake, or none.

use std::path::PathBuf;

use crate::sandbox;

#[derive(Debug, PartialEq, Eq)]
pub enum Source {
    /// polkit's own helper, through its socket or the setuid wrapper.
    Real,
    /// A sandbox's fake helper.
    Fake(PathBuf),
    /// A sandbox without a usable fake: no helper at all.
    Refused,
}

/// The helper for this process's environment.
pub fn source() -> Source {
    let var = |name| std::env::var(name).ok();
    choose(
        var("ISLA_SANDBOX_OWNED").as_deref(),
        var("DBUS_SYSTEM_BUS_ADDRESS").as_deref(),
        var("ISLA_POLKIT_HELPER").as_deref(),
    )
}

/// Outside a sandbox always the real helper, whatever `fake` says; inside
/// one only an absolute `fake`, and only when the system bus is the
/// sandbox's own.
fn choose(owned: Option<&str>, address: Option<&str>, fake: Option<&str>) -> Source {
    let inside = owned.is_some_and(|dir| !dir.trim_end_matches('/').is_empty());
    if !inside {
        return Source::Real;
    }
    match fake.filter(|path| path.starts_with('/')) {
        Some(path) if sandbox::allowed(owned, address) => Source::Fake(PathBuf::from(path)),
        _ => Source::Refused,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const DIR: Option<&str> = Some("/tmp/isla-AbC123");
    const OWN_BUS: Option<&str> = Some("unix:path=/tmp/isla-AbC123/r/system_bus_socket");
    const FAKE: Option<&str> = Some("/tmp/isla-AbC123/polkit-helper");

    #[test]
    fn the_installed_build_ignores_the_fake() {
        assert_eq!(choose(None, None, FAKE), Source::Real);
        assert_eq!(choose(None, OWN_BUS, FAKE), Source::Real);
        assert_eq!(choose(Some(""), OWN_BUS, FAKE), Source::Real, "an empty directory is no sandbox");
    }

    #[test]
    fn a_sandbox_takes_its_fake_only_behind_the_fence() {
        assert_eq!(choose(DIR, OWN_BUS, FAKE), Source::Fake(PathBuf::from(FAKE.unwrap())));
        assert_eq!(choose(DIR, Some("unix:path=/run/dbus/system_bus_socket"), FAKE), Source::Refused);
        assert_eq!(choose(DIR, None, FAKE), Source::Refused);
    }

    #[test]
    fn a_sandbox_never_falls_back_to_the_real_helper() {
        assert_eq!(choose(DIR, OWN_BUS, None), Source::Refused);
        assert_eq!(choose(DIR, OWN_BUS, Some("polkit-helper")), Source::Refused, "a relative path");
    }
}
