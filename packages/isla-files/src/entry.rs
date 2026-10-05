//! The Entry every command reports for a file (PROTOCOL.md, "Entry").

use std::fs::Metadata;
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};

use serde_json::{Value, json};

/// Directories report how many entries they hold, up to this.
const ITEMS_CAP: usize = 9999;

pub fn home() -> PathBuf {
    std::env::var_os("HOME").map(PathBuf::from).unwrap_or_else(|| PathBuf::from("/"))
}

/// `path` with the home directory shortened to `~`.
pub fn tilde(path: &Path) -> String {
    let home = home();
    match path.strip_prefix(&home) {
        Ok(rest) if rest.as_os_str().is_empty() => "~".into(),
        Ok(rest) => format!("~/{}", rest.display()),
        Err(_) => path.display().to_string(),
    }
}

/// The Entry for `path`, following a symlink to its target (a dangling
/// link reports the link itself). `None` if it does not exist or its name
/// is not UTF-8.
pub fn entry(path: &Path, count_items: bool) -> Option<Value> {
    let link_meta = std::fs::symlink_metadata(path).ok()?;
    let link = link_meta.file_type().is_symlink();
    let meta = if link { std::fs::metadata(path).unwrap_or(link_meta) } else { link_meta };
    entry_from(path, &meta, link, count_items)
}

/// The Entry for `path` from metadata already at hand (`meta` describes the
/// target when `link` is set).
pub fn entry_from(path: &Path, meta: &Metadata, link: bool, count_items: bool) -> Option<Value> {
    let name = match path.file_name() {
        Some(name) => name.to_str()?.to_owned(),
        None => path.to_str()?.to_owned(),
    };
    let parent = path.parent().and_then(Path::to_str).unwrap_or("").to_owned();
    let dir = meta.is_dir();
    let executable = !dir && meta.permissions().mode() & 0o111 != 0;
    let mime = mime_of(&name, dir);
    let kind = kind_of(&name, &mime, dir, executable);
    let items = if dir && count_items { count_entries(path) } else { -1 };
    let mtime = meta.mtime();
    let thumb = if matches!(kind, "image" | "video" | "pdf") {
        crate::thumbs::cached(path, mtime).unwrap_or_default()
    } else {
        String::new()
    };
    Some(json!({
        "name": name,
        "path": path.to_str()?,
        "parent": parent,
        "dir": dir,
        "size": if dir { 0 } else { meta.len() },
        "mtime": mtime,
        "kind": kind,
        "mime": mime,
        "hidden": name.starts_with('.'),
        "link": link,
        "items": items,
        "thumb": thumb,
    }))
}

fn count_entries(path: &Path) -> i64 {
    match std::fs::read_dir(path) {
        Ok(entries) => entries.take(ITEMS_CAP).count() as i64,
        Err(_) => -1,
    }
}

/// MIME type from the name; directories are `inode/directory`.
pub fn mime_of(name: &str, dir: bool) -> String {
    if dir {
        return "inode/directory".into();
    }
    let lower = name.to_ascii_lowercase();
    // Common names mime_guess does not know or gets wrong for a desktop.
    let ext = lower.rsplit_once('.').map(|(_, ext)| ext).unwrap_or("");
    let special = match ext {
        "md" | "markdown" => Some("text/markdown"),
        "nix" => Some("text/x-nix"),
        "qml" => Some("text/x-qml"),
        "rs" => Some("text/rust"),
        "ts" | "tsx" => Some("text/x-typescript"),
        "heic" | "heif" => Some("image/heif"),
        "avif" => Some("image/avif"),
        "opus" => Some("audio/ogg"),
        "mkv" => Some("video/x-matroska"),
        "3gp" => Some("video/3gpp"),
        "log" | "conf" | "ini" | "cfg" => Some("text/plain"),
        _ => None,
    };
    if let Some(mime) = special {
        return mime.into();
    }
    if !lower.contains('.') {
        let plain = matches!(
            lower.as_str(),
            "readme" | "license" | "copying" | "makefile" | "dockerfile" | "changelog" | "authors"
        );
        return if plain { "text/plain" } else { "application/octet-stream" }.into();
    }
    mime_guess::from_path(&lower).first_raw().unwrap_or("application/octet-stream").to_owned()
}

/// The coarse kind the UI picks icons and previews by.
pub fn kind_of(name: &str, mime: &str, dir: bool, executable: bool) -> &'static str {
    if dir {
        return "folder";
    }
    let lower = name.to_ascii_lowercase();
    let ext = lower.rsplit_once('.').map(|(_, ext)| ext).unwrap_or("");
    const CODE: &[&str] = &[
        "rs", "c", "h", "cc", "cpp", "hpp", "py", "js", "mjs", "ts", "tsx", "jsx", "go", "java", "kt", "rb",
        "php", "sh", "bash", "zsh", "fish", "nix", "qml", "lua", "json", "toml", "yaml", "yml", "xml",
        "html", "css", "scss", "sql", "swift", "zig", "hs", "ex", "exs", "cs", "vue", "svelte",
    ];
    const ARCHIVE: &[&str] =
        &["zip", "tar", "gz", "tgz", "bz2", "xz", "zst", "7z", "rar", "iso", "deb", "rpm", "apk", "jar"];
    const DOCUMENT: &[&str] = &["doc", "docx", "odt", "rtf", "epub", "pages"];
    const SHEET: &[&str] = &["xls", "xlsx", "ods", "csv", "tsv", "numbers"];
    const SLIDES: &[&str] = &["ppt", "pptx", "odp", "key"];
    const FONT: &[&str] = &["ttf", "otf", "woff", "woff2"];
    if ext == "pdf" {
        "pdf"
    } else if mime.starts_with("image/") {
        "image"
    } else if mime.starts_with("video/") {
        "video"
    } else if mime.starts_with("audio/") {
        "audio"
    } else if ARCHIVE.contains(&ext) {
        "archive"
    } else if DOCUMENT.contains(&ext) {
        "document"
    } else if SHEET.contains(&ext) {
        "spreadsheet"
    } else if SLIDES.contains(&ext) {
        "presentation"
    } else if FONT.contains(&ext) {
        "font"
    } else if CODE.contains(&ext) {
        "code"
    } else if mime.starts_with("text/") {
        "text"
    } else if executable {
        "executable"
    } else {
        "other"
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn kinds() {
        assert_eq!(kind_of("a.PNG", &mime_of("a.PNG", false), false, false), "image");
        assert_eq!(kind_of("a.pdf", &mime_of("a.pdf", false), false, false), "pdf");
        assert_eq!(kind_of("a.mkv", &mime_of("a.mkv", false), false, false), "video");
        assert_eq!(kind_of("main.rs", &mime_of("main.rs", false), false, false), "code");
        assert_eq!(kind_of("notes.md", &mime_of("notes.md", false), false, false), "text");
        assert_eq!(kind_of("x", &mime_of("x", false), false, true), "executable");
        assert_eq!(kind_of("d", "inode/directory", true, true), "folder");
    }
}
