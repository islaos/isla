//! XDG user directories (`user-dirs.dirs`) and their sidebar places.

use std::collections::HashMap;
use std::path::{Path, PathBuf};

use serde_json::Value;

use super::{display_name, place};
use crate::entry::home;
use crate::fs::sys;

/// Parses `user-dirs.dirs` (`XDG_DOCUMENTS_DIR="$HOME/Documents"`) into
/// `DOCUMENTS -> path`. Only `$HOME/...` and absolute values are valid.
fn parse_user_dirs(text: &str, home: &Path) -> HashMap<String, PathBuf> {
    let mut dirs = HashMap::new();
    for line in text.lines() {
        let line = line.trim();
        if line.starts_with('#') {
            continue;
        }
        let Some((key, value)) = line.split_once('=') else { continue };
        let Some(name) = key.trim().strip_prefix("XDG_").and_then(|k| k.strip_suffix("_DIR")) else {
            continue;
        };
        let value = value.trim().trim_matches('"');
        let path = if let Some(rest) = value.strip_prefix("$HOME") {
            let rest = rest.trim_start_matches('/');
            if rest.is_empty() { home.to_path_buf() } else { home.join(rest) }
        } else if value.starts_with('/') {
            PathBuf::from(value)
        } else {
            continue;
        };
        dirs.insert(name.to_owned(), path);
    }
    dirs
}

fn user_dirs() -> HashMap<String, PathBuf> {
    let home = home();
    let text = std::fs::read_to_string(sys::config_home().join("user-dirs.dirs")).unwrap_or_default();
    let mut dirs = parse_user_dirs(&text, &home);
    for (key, name) in [
        ("DESKTOP", "Desktop"),
        ("DOCUMENTS", "Documents"),
        ("DOWNLOAD", "Downloads"),
        ("MUSIC", "Music"),
        ("PICTURES", "Pictures"),
        ("VIDEOS", "Videos"),
    ] {
        dirs.entry(key.to_owned()).or_insert_with(|| home.join(name));
    }
    dirs
}

/// The user directory places that exist, skipping `home` and duplicates.
pub(super) fn user_places(home: &Path) -> Vec<Value> {
    let dirs = user_dirs();
    let mut list = Vec::new();
    let mut seen = vec![home.to_path_buf()];
    for (key, icon) in [
        ("DESKTOP", "desktop"),
        ("DOCUMENTS", "documents"),
        ("DOWNLOAD", "downloads"),
        ("MUSIC", "music"),
        ("PICTURES", "pictures"),
        ("SCREENSHOTS", "screenshots"),
        ("VIDEOS", "videos"),
    ] {
        let path = if key == "SCREENSHOTS" {
            dirs.get("PICTURES").map(|p| p.join("Screenshots"))
        } else {
            dirs.get(key).cloned()
        };
        let Some(path) = path.filter(|p| p.is_dir() && !seen.contains(p)) else { continue };
        let name = if key == "SCREENSHOTS" { "Screenshots".to_owned() } else { display_name(&path) };
        list.push(place(&name, &path.to_string_lossy(), icon, "user"));
        seen.push(path);
    }
    list
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn user_dirs_file() {
        let text = "# comment\nXDG_DESKTOP_DIR=\"$HOME/Desktop\"\nXDG_DOWNLOAD_DIR=\"$HOME/Stuff/Downloads\"\n\
                    XDG_TEMPLATES_DIR=\"$HOME/\"\nXDG_MUSIC_DIR=\"/data/music\"\nXDG_BAD_DIR=\"relative\"\n";
        let dirs = parse_user_dirs(text, Path::new("/home/u"));
        assert_eq!(dirs["DESKTOP"], PathBuf::from("/home/u/Desktop"));
        assert_eq!(dirs["DOWNLOAD"], PathBuf::from("/home/u/Stuff/Downloads"));
        assert_eq!(dirs["TEMPLATES"], PathBuf::from("/home/u"));
        assert_eq!(dirs["MUSIC"], PathBuf::from("/data/music"));
        assert!(!dirs.contains_key("BAD"));
    }
}
