//! The sandbox's stand-in for `restic mount` (`ISLA_RESTIC_MOUNT_FAKE=1`;
//! FUSE cannot mount in its user namespace): each tag's latest snapshot
//! restored once into `tags/<tag>/latest` under the mount point, beside
//! empty `hosts`, `ids` and `snapshots` (owners it cannot set there are
//! no failure), and removed when it stops.

use std::collections::BTreeSet;
use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow};
use serde_json::Value;

use super::super::{Restic, Said};
use super::{Served, prepare};

struct Restored {
    path: PathBuf,
}

impl Served for Restored {
    fn alive(&mut self) -> bool {
        self.path.join("tags").is_dir()
    }

    fn stop(&mut self) {
        clear(&self.path);
    }

    fn release(&mut self) -> bool {
        self.stop();
        true
    }
}

/// Empties the mount point.
fn clear(path: &Path) {
    let Ok(dir) = std::fs::read_dir(path) else { return };
    for entry in dir.flatten() {
        let _ = std::fs::remove_dir_all(entry.path());
    }
}

/// Every tag of the snapshots in `restic snapshots --json` output.
pub fn tags(text: &str) -> BTreeSet<String> {
    let snapshots: Vec<Value> = serde_json::from_str(text).unwrap_or_default();
    snapshots
        .iter()
        .flat_map(|snapshot| snapshot["tags"].as_array().cloned().unwrap_or_default())
        .filter_map(|tag| tag.as_str().map(str::to_owned))
        .filter(|tag| !tag.is_empty() && !tag.contains(['/', '\0']) && tag != "." && tag != "..")
        .collect()
}

/// Restores `remote`'s snapshots at `path`.
pub fn start(remote: &str, path: &Path) -> Result<Box<dyn Served>> {
    restore(&Restic::for_remote(remote)?, path)
}

pub fn restore(restic: &Restic, path: &Path) -> Result<Box<dyn Served>> {
    prepare(path)?;
    clear(path);
    for dir in ["hosts", "ids", "snapshots", "tags"] {
        std::fs::create_dir_all(path.join(dir))?;
    }
    let listed = restic.output(&["snapshots", "--json"])?;
    for tag in tags(&listed) {
        let target = path.join("tags").join(&tag).join("latest");
        let target = target.to_str().ok_or_else(|| anyhow!("not a UTF-8 path: {}", target.display()))?;
        restore_tag(restic, &tag, target)?;
    }
    Ok(Box::new(Restored { path: path.to_owned() }))
}

/// Restores `tag`'s latest snapshot at `target`. In the sandbox's user
/// namespace restic cannot give files of unmapped owners (the source's
/// parents, root's) their owner and exits 1 after restoring everything:
/// a run whose only errors are ownership ones counts as restored.
fn restore_tag(restic: &Restic, tag: &str, target: &str) -> Result<()> {
    let args = ["restore", "latest", "--tag", tag, "--target", target];
    let out = restic.command(&args).output()?;
    let stderr = String::from_utf8_lossy(&out.stderr);
    if out.status.success() || (out.status.code() == Some(1) && only_ownership(&stderr)) {
        return Ok(());
    }
    let mut said = Said::default();
    stderr.lines().for_each(|line| said.note(line));
    Err(said.failure(out.status.code(), "restic restore failed").into())
}

/// Whether restore's stderr reports errors, all of them setting owners.
pub fn only_ownership(stderr: &str) -> bool {
    let ignored: Vec<&str> = stderr.lines().filter(|line| line.contains("ignoring error for")).collect();
    let fatal_other = stderr
        .lines()
        .map(str::trim)
        .any(|line| line.starts_with("Fatal:") && !line.starts_with("Fatal: There were"));
    !ignored.is_empty() && !fatal_other && ignored.iter().all(|line| line.contains("chown"))
}
