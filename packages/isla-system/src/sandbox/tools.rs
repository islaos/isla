//! The machine-bound programs and data a sandbox must not reach: the Steam
//! root and the secret-tool.

use super::{inside, owned_dir};

/// The Steam root: `$HOME/.local/share/Steam` outside a sandbox
/// (`ISLA_STEAM_ROOT` ignored); inside one only an `ISLA_STEAM_ROOT` under
/// the sandbox's directory, else None (never the machine's Steam).
pub fn steam_root() -> Option<std::path::PathBuf> {
    let owned = std::env::var("ISLA_SANDBOX_OWNED").ok();
    let over = std::env::var("ISLA_STEAM_ROOT").ok();
    let home = std::env::var("HOME").ok();
    root(owned.as_deref(), over.as_deref(), home.as_deref()).map(Into::into)
}

fn root(owned: Option<&str>, over: Option<&str>, home: Option<&str>) -> Option<String> {
    match owned_dir(owned) {
        None => home.filter(|home| home.starts_with('/')).map(|home| format!("{home}/.local/share/Steam")),
        Some(dir) => over.filter(|path| inside(dir, path)).map(str::to_string),
    }
}

/// The secret-tool to run: `secret-tool` from PATH; `ISLA_SECRET_TOOL`
/// only inside a sandbox (a fake keyring), ignored outside.
pub fn secret_tool() -> String {
    let owned = std::env::var("ISLA_SANDBOX_OWNED").ok();
    let over = std::env::var("ISLA_SECRET_TOOL").ok();
    tool(owned.as_deref(), over.as_deref())
}

fn tool(owned: Option<&str>, over: Option<&str>) -> String {
    match (owned_dir(owned), over.filter(|path| !path.is_empty())) {
        (Some(_), Some(path)) => path.to_string(),
        _ => "secret-tool".to_string(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const DIR: Option<&str> = Some("/tmp/isla-AbC123");

    #[test]
    fn the_steam_root_override_needs_a_sandbox() {
        let home = Some("/home/u");
        let default = Some("/home/u/.local/share/Steam".to_string());
        assert_eq!(root(None, None, home), default);
        assert_eq!(root(None, Some("/tmp/steam"), home), default, "the variable is ignored outside");
        assert_eq!(root(None, None, Some("rel")), None);
        assert_eq!(root(DIR, None, home), None, "never the machine's Steam from a sandbox");
        assert_eq!(root(DIR, Some("/tmp/steam"), home), None);
        assert_eq!(root(DIR, Some("/tmp/isla-AbC123/../steam"), home), None);
        assert_eq!(
            root(DIR, Some("/tmp/isla-AbC123/steam"), home).as_deref(),
            Some("/tmp/isla-AbC123/steam")
        );
    }

    #[test]
    fn the_secret_tool_override_needs_a_sandbox() {
        assert_eq!(tool(None, None), "secret-tool");
        assert_eq!(tool(None, Some("/tmp/fake.sh")), "secret-tool");
        assert_eq!(tool(Some(""), Some("/tmp/fake.sh")), "secret-tool");
        assert_eq!(tool(DIR, Some("")), "secret-tool");
        assert_eq!(tool(DIR, Some("/tmp/fake.sh")), "/tmp/fake.sh");
    }
}
