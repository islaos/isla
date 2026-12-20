// MIME type and kind of an entry from its name.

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
