//! Free names for new files: Nautilus-style "keep both" copies
//! (`name (2).ext`) and numbered new items (`name 2`).

use std::path::{Path, PathBuf};

/// Double extensions kept whole, so `x.tar.gz` becomes `x (2).tar.gz`.
const DOUBLE: &[&str] = &[".tar.gz", ".tar.bz2", ".tar.xz", ".tar.zst", ".tar.lz", ".tar.lzma", ".tar.z"];

/// Splits `name` into stem and extension (with its dot). Folders and
/// dotfiles without a second dot have no extension.
pub fn split_ext(name: &str, dir: bool) -> (&str, &str) {
    if dir {
        return (name, "");
    }
    let lower = name.to_ascii_lowercase();
    for double in DOUBLE {
        if lower.len() > double.len() && lower.ends_with(double) {
            let cut = name.len() - double.len();
            return (&name[..cut], &name[cut..]);
        }
    }
    // A leading dot marks a hidden file, not an extension.
    match name[1.min(name.len())..].rfind('.') {
        Some(at) if at + 2 < name.len() => (&name[..at + 1], &name[at + 1..]),
        _ => (name, ""),
    }
}

/// `stem (n)` already present in `stem`: returns the bare stem and `n`.
fn strip_copy_number(stem: &str) -> (&str, u64) {
    let parsed = stem.strip_suffix(')').and_then(|body| {
        let at = body.rfind(" (")?;
        let digits = &body[at + 2..];
        let plain =
            !digits.is_empty() && !digits.starts_with('0') && digits.bytes().all(|b| b.is_ascii_digit());
        let n: u64 = digits.parse().ok().filter(|_| plain)?;
        (n >= 2).then_some((&body[..at], n))
    });
    parsed.unwrap_or((stem, 1))
}

/// The keep-both name `step` copies after `name` (step 1 is `name (2)`);
/// a name that already carries a copy number counts on from it.
pub fn keep_both_name(name: &str, dir: bool, step: u64) -> String {
    let (stem, ext) = split_ext(name, dir);
    let (bare, from) = strip_copy_number(stem);
    format!("{bare} ({}){ext}", from + step)
}

/// The first keep-both path for `name` in `dir` that does not exist.
pub fn keep_both(dir: &Path, name: &str, is_dir: bool) -> PathBuf {
    (1..)
        .map(|step| dir.join(keep_both_name(name, is_dir, step)))
        .find(|path| std::fs::symlink_metadata(path).is_err())
        .expect("an unbounded range always finds a free name")
}

/// `name`, then `name 2`, `name 3`... (number before the extension of a
/// file) for the first that does not exist in `dir`.
pub fn numbered(dir: &Path, name: &str, is_dir: bool) -> PathBuf {
    let first = dir.join(name);
    if std::fs::symlink_metadata(&first).is_err() {
        return first;
    }
    let (stem, ext) = split_ext(name, is_dir);
    (2..)
        .map(|n| dir.join(format!("{stem} {n}{ext}")))
        .find(|path| std::fs::symlink_metadata(path).is_err())
        .expect("an unbounded range always finds a free name")
}

/// A single path component the user typed: not empty, no slash, not `.`
/// or `..`.
pub fn check_name(name: &str) -> anyhow::Result<()> {
    if name.is_empty() || name == "." || name == ".." || name.contains('/') || name.contains('\0') {
        anyhow::bail!("“{name}” is not a valid name");
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn keep_both_names() {
        assert_eq!(keep_both_name("a.txt", false, 1), "a (2).txt");
        assert_eq!(keep_both_name("a (2).txt", false, 1), "a (3).txt");
        assert_eq!(keep_both_name("a (2).txt", false, 2), "a (4).txt");
        assert_eq!(keep_both_name("x.tar.gz", false, 1), "x (2).tar.gz");
        assert_eq!(keep_both_name(".bashrc", false, 1), ".bashrc (2)");
        assert_eq!(keep_both_name(".config.json", false, 1), ".config (2).json");
        assert_eq!(keep_both_name("Photos", true, 1), "Photos (2)");
        assert_eq!(keep_both_name("v1.2", true, 1), "v1.2 (2)");
        assert_eq!(keep_both_name("Photos (2)", true, 1), "Photos (3)");
        assert_eq!(keep_both_name("noext", false, 1), "noext (2)");
        assert_eq!(keep_both_name("trailing.", false, 1), "trailing. (2)");
        assert_eq!(keep_both_name("a (1).txt", false, 1), "a (1) (2).txt");
    }

    #[test]
    fn keep_both_skips_taken() {
        let dir = tempfile::tempdir().unwrap();
        std::fs::write(dir.path().join("a.txt"), "").unwrap();
        std::fs::write(dir.path().join("a (2).txt"), "").unwrap();
        assert_eq!(keep_both(dir.path(), "a.txt", false), dir.path().join("a (3).txt"));
        assert_eq!(keep_both(dir.path(), "a (2).txt", false), dir.path().join("a (3).txt"));
    }

    #[test]
    fn numbered_names() {
        let dir = tempfile::tempdir().unwrap();
        assert_eq!(numbered(dir.path(), "New Folder", true), dir.path().join("New Folder"));
        std::fs::create_dir(dir.path().join("New Folder")).unwrap();
        assert_eq!(numbered(dir.path(), "New Folder", true), dir.path().join("New Folder 2"));
        std::fs::create_dir(dir.path().join("New Folder 2")).unwrap();
        assert_eq!(numbered(dir.path(), "New Folder", true), dir.path().join("New Folder 3"));
        std::fs::write(dir.path().join("notes.txt"), "").unwrap();
        assert_eq!(numbered(dir.path(), "notes.txt", false), dir.path().join("notes 2.txt"));
    }

    #[test]
    fn bad_names() {
        assert!(check_name("a/b").is_err());
        assert!(check_name("..").is_err());
        assert!(check_name("").is_err());
        assert!(check_name("ok name.txt").is_ok());
    }
}
