//! Recent files from `$XDG_DATA_HOME/recently-used.xbel` (the file GTK
//! apps share), and recording the files the island opens in it.

mod edit;
mod parse;
#[cfg(test)]
mod tests;

use std::io::Write;
use std::os::unix::fs::OpenOptionsExt;
use std::path::{Path, PathBuf};
use std::sync::Mutex;

use anyhow::{Context, Result, anyhow};
use serde_json::Value;

use super::sys;
use edit::add_bookmark;
use parse::{href_path, parse_xbel};

fn xbel_path() -> PathBuf {
    sys::data_home().join("recently-used.xbel")
}

/// Recent files that still exist, newest first: Entry plus `used`.
pub fn recents(limit: usize) -> Vec<Value> {
    let text = std::fs::read_to_string(xbel_path()).unwrap_or_default();
    parse_xbel(&text)
        .into_iter()
        .filter_map(|b| {
            let path = href_path(&b.href)?;
            let mut entry = crate::entry::entry(&path, false)?;
            entry.as_object_mut()?.insert("used".into(), b.used.into());
            Some(entry)
        })
        .take(limit)
        .collect()
}

fn now_stamp() -> String {
    chrono::Utc::now().format("%Y-%m-%dT%H:%M:%S%.6fZ").to_string()
}

/// Records that `path` was opened with `app` in recently-used.xbel,
/// replacing the file atomically.
pub fn record(path: &Path, app: &str, exec: &str) -> Result<()> {
    static WRITING: Mutex<()> = Mutex::new(());
    let _guard = sys::lock(&WRITING);
    let file = xbel_path();
    let text = match std::fs::read_to_string(&file) {
        Ok(text) => text,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => String::new(),
        Err(e) => return Err(e).context("reading recently-used.xbel"),
    };
    let name = path.file_name().and_then(|n| n.to_str()).unwrap_or("");
    let mime = crate::entry::mime_of(name, false);
    let href = crate::thumbs::uri_for(path);
    let updated = add_bookmark(&text, &href, &mime, app, exec, &now_stamp())?;
    write_atomic(&file, updated.as_bytes(), 0o600)
}

/// Writes `bytes` to a temporary file next to `file`, with permissions
/// `mode` (less the umask), and renames it over.
pub fn write_atomic(file: &Path, bytes: &[u8], mode: u32) -> Result<()> {
    let dir = file.parent().ok_or_else(|| anyhow!("no parent for {}", file.display()))?;
    std::fs::create_dir_all(dir)?;
    let name = file.file_name().and_then(|n| n.to_str()).unwrap_or("file");
    let temp = dir.join(format!(".{name}.{}.tmp", std::process::id()));
    let result = (|| -> std::io::Result<()> {
        let mut out =
            std::fs::OpenOptions::new().write(true).create(true).truncate(true).mode(mode).open(&temp)?;
        out.write_all(bytes)?;
        out.sync_all()?;
        std::fs::rename(&temp, file)
    })();
    if result.is_err() {
        let _ = std::fs::remove_file(&temp);
    }
    result.with_context(|| format!("writing {}", file.display()))
}
