//! `polkitResolve {command, exe}`: whether a desktop entry's command runs
//! the program `exe` (a window's process, as the kernel reports it), by
//! full resolved paths, never by name: the island names the origin by the
//! entry only when it does. Nix's wrappers count: a wrapper script runs
//! `.<name>-wrapped` beside it in the same store directory.

use std::path::{Path, PathBuf};

use serde_json::json;

use crate::proto::Req;

pub fn handle(req: Req) {
    let (Some(command), Some(exe)) = (req.str("command"), req.str("exe")) else {
        return req.fail("invalid", "polkitResolve needs command and exe");
    };
    let same =
        resolve(command, std::env::var_os("PATH").as_deref()).is_some_and(|path| runs(&path, Path::new(exe)));
    req.ok(json!({ "same": same }));
}

/// The canonical file `command` names: a path as it is, a bare name
/// through `path` (PATH), as a launcher would.
fn resolve(command: &str, path: Option<&std::ffi::OsStr>) -> Option<PathBuf> {
    if command.is_empty() {
        return None;
    }
    let found = if command.contains('/') {
        PathBuf::from(command)
    } else {
        std::env::split_paths(path?).map(|dir| dir.join(command)).find(|p| p.is_file())?
    };
    std::fs::canonicalize(found).ok().filter(|p| p.is_file())
}

/// `resolved` is `exe`, or the Nix wrapper of it.
fn runs(resolved: &Path, exe: &Path) -> bool {
    if resolved == exe {
        return true;
    }
    let (Some(name), Some(exe_name)) = (resolved.file_name(), exe.file_name()) else { return false };
    let wrapped = format!(".{}-wrapped", name.to_string_lossy());
    resolved.parent() == exe.parent() && exe_name.to_string_lossy() == wrapped
}

#[cfg(test)]
mod tests {
    use std::os::unix::fs::symlink;

    use super::*;

    #[test]
    fn names_resolve_through_path_and_links() {
        let dir = std::env::temp_dir().join(format!("isla-polkit-resolve-{}", std::process::id()));
        let (bin, profile) = (dir.join("store/bin"), dir.join("profile"));
        std::fs::create_dir_all(&bin).unwrap();
        std::fs::create_dir_all(&profile).unwrap();
        std::fs::write(bin.join("kitty"), "").unwrap();
        symlink(bin.join("kitty"), profile.join("kitty")).unwrap();
        let path = std::env::join_paths([dir.join("nowhere"), profile.clone()]).unwrap();
        let real = std::fs::canonicalize(bin.join("kitty")).unwrap();
        assert_eq!(resolve("kitty", Some(&path)), Some(real.clone()));
        assert_eq!(resolve(profile.join("kitty").to_str().unwrap(), None), Some(real));
        assert_eq!(resolve("ghostty", Some(&path)), None);
        assert_eq!(resolve("", Some(&path)), None);
        let _ = std::fs::remove_dir_all(dir);
    }

    #[test]
    fn only_the_program_itself_or_its_nix_wrapper_matches() {
        let wrapper = Path::new("/nix/store/h-ghostty/bin/ghostty");
        assert!(runs(wrapper, wrapper));
        assert!(runs(wrapper, Path::new("/nix/store/h-ghostty/bin/.ghostty-wrapped")));
        assert!(
            !runs(wrapper, Path::new("/nix/store/other-ghostty/bin/.ghostty-wrapped")),
            "another package"
        );
        assert!(!runs(wrapper, Path::new("/home/me/bin/ghostty")), "the same name elsewhere");
        assert!(!runs(wrapper, Path::new("/nix/store/h-ghostty/bin/.kitty-wrapped")));
    }
}
