//! Google Drive through rclone (PROTOCOL.md, "Google Drive"; design in
//! docs/drive/README.md): accounts as places, browsing, copies, sign in,
//! folder backups (packed ones through restic), Quick Look previews,
//! packed backups' mounts and the `isla-files drive` command lines.

mod backup;
mod config;
mod path;
mod preview;
mod rclone;
mod remote;
mod restic;
#[cfg(test)]
mod tests;

use std::path::PathBuf;

use anyhow::{Result, bail};
use serde_json::json;

use crate::proto::{Handled, Req};

pub use path::{is_drive, refuse};
pub use preview::read_text;
pub use remote::{list, places};

/// Serves the Drive commands; `Err(req)` for any other.
pub fn handle(req: Req) -> Handled {
    remote::handle(req).or_else(backup::handle).or_else(preview::handle).or_else(restic::handle)
}

/// Asks every account's storage, empties the previews' copies and
/// unmounts the packed backups an earlier core left, at the core's start.
pub fn start() {
    preview::start();
    restic::mount::start();
    remote::refresh_all();
}

/// Where the packed backups mount (`copy` reads their version links
/// there as folders).
pub fn packed_root() -> PathBuf {
    restic::mount::root()
}

/// Keeps the packed backups' mounts that `sources` are in from stopping
/// while the returned holds live (a copy restoring from them).
pub fn hold_packed(sources: &[PathBuf]) -> Vec<restic::mount::Hold> {
    restic::mount::hold(sources)
}

/// Fails for a path inside a packed backup's mount, in commands that
/// would read whole files over the network (`thumbs`).
pub fn refuse_packed(path: &str) -> Result<()> {
    if restic::mount::is_packed(path) {
        bail!("not available in a packed backup: {path}");
    }
    Ok(())
}

/// The directories whose changes are `driveBackupsChanged`: the config's
/// and the run states'.
pub fn watch_dirs() -> (PathBuf, PathBuf) {
    (config::dir(), backup::state_dir())
}

/// The backups or a run's state changed (the watcher, debounced).
pub fn backups_changed() {
    crate::proto::event("driveBackupsChanged", json!({}));
    remote::after_runs();
}

const USAGE: &str = "usage: isla-files drive run ID [--manual] | isla-files drive due";

/// `isla-files drive run <id> [--manual]` and `isla-files drive due`.
pub fn cli(args: &[String]) -> Result<()> {
    match args.first().map(String::as_str) {
        Some("run") => {
            let Some(id) = args.get(1).filter(|id| !id.starts_with('-')) else { bail!("{USAGE}") };
            let manual = args[2..].iter().any(|arg| arg == "--manual");
            backup::run(id, manual)
        }
        Some("due") if args.len() == 1 => backup::due(),
        _ => bail!("{USAGE}"),
    }
}
