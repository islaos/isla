//! Quick Look on Drive files without saving them (PROTOCOL.md, "Google
//! Drive", "Previews"): `driveUrl` streams from a local `rclone serve
//! http`, `driveFetch` copies a PDF into memory, `readText` cats the start.

mod child;
mod fetch;
#[cfg(test)]
mod fetch_tests;
mod serve;
#[cfg(test)]
mod tests;

use std::path::Path;

use anyhow::{Result, bail};
use serde_json::{Value, json};

use fetch::Known;

pub(super) use child::{die_with_core, spawn_lasting};

use super::path::DrivePath;
use super::rclone;
use crate::proto::{Handled, Req};

/// `copyto`'s cap: rclone stops at `fetch::MAX_FILE` bytes (exit 8, "max
/// transfer limit reached", `drive:tooBig`) and removes the partial file.
const CAP: &[&str] = &["--max-transfer", "64Mi", "--cutoff-mode", "hard"];

/// Serves `driveUrl` and `driveFetch`; `Err(req)` for any other.
pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "driveUrl" => req.spawn(|r| {
            let file = file(&r.str("path")?)?;
            Ok(json!({ "url": serve::url(&file.remote, &file.path)? }))
        }),
        "driveFetch" => req.spawn(|r| {
            let file = DrivePath::parse(&r.str("path")?)?;
            let known = match cached(&file)? {
                Some(known) => known,
                None => stat(&file)?,
            };
            let copy = |to: &Path| -> Result<()> {
                let (from, to) = (file.target(), to.to_string_lossy());
                rclone::output(&[&["copyto"][..], CAP, &[from.as_str(), to.as_ref()]].concat())?;
                Ok(())
            };
            let local = fetch::fetch(&fetch::dir(), &file, &known, &copy)?;
            Ok(json!({ "path": local }))
        }),
        _ => return Err(req),
    }
    Ok(())
}

/// Empties the copies of the last run (the core's start).
pub fn start() {
    fetch::clear(&fetch::dir());
}

/// `readText` on a Drive file: its first `max` bytes, as for a local file.
pub fn read_text(path: &str, max: u64) -> Result<Value> {
    let file = file(path)?;
    let count = max.saturating_add(1).to_string();
    let bytes = rclone::output_bytes(&["cat", "--count", &count, &file.target()])?;
    Ok(crate::preview::text_reply(bytes, max))
}

/// A Drive path that may name a file: not an account's root, nor a folder
/// the listing cache knows (no rclone call; the island only asks for files).
fn file(path: &str) -> Result<DrivePath> {
    let file = DrivePath::parse(path)?;
    cached(&file)?;
    Ok(file)
}

/// What the listing cache knows of a file, refusing a folder.
fn cached(file: &DrivePath) -> Result<Option<Known>> {
    if file.path.is_empty() {
        bail!("{file} is a folder");
    }
    match super::remote::known(file) {
        Some((true, ..)) => bail!("{file} is a folder"),
        Some((false, size, mtime)) => Ok(Some(Known { size, mtime })),
        None => Ok(None),
    }
}

/// What `lsjson --stat` says of a file the listing cache does not know,
/// refusing a folder (`copyto` would copy its whole tree).
fn stat(file: &DrivePath) -> Result<Known> {
    let item = super::remote::stat(file)?;
    if item.dir {
        bail!("{file} is a folder");
    }
    Ok(Known { size: item.size, mtime: item.mtime })
}
