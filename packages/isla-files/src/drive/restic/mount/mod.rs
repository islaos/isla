//! `drivePackedMount`: one `restic mount` per account at
//! `$XDG_RUNTIME_DIR/isla/packed/<remote>`, started by the first call,
//! stopped 10 minutes after the last use (a call, or the end of a copy
//! out of it) unless a file in it is open, started again when it died,
//! and unmounted at the core's start when an earlier core left it mounted.
//! `ISLA_RESTIC_MOUNT_FAKE=1` restores the latest snapshots there instead
//! (the sandbox, where FUSE cannot mount).

mod fake;
mod serve;
#[cfg(test)]
mod tests;

use std::collections::{BTreeSet, HashMap};
use std::os::unix::fs::{DirBuilderExt, MetadataExt};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::{Arc, LazyLock, Mutex};
use std::time::{Duration, Instant};

use anyhow::{Result, bail};
use serde_json::json;

use super::super::path::valid_remote;
use crate::fs::sys::lock;
use crate::proto::{Handled, Req};

/// A mount unused this long stops.
const IDLE: Duration = Duration::from_secs(10 * 60);
/// How often idle mounts are looked for.
const REAP_EVERY: Duration = Duration::from_secs(30);

/// A running mount.
pub trait Served: Send {
    fn alive(&mut self) -> bool;
    /// Stops it and leaves its folder unmounted.
    fn stop(&mut self);
    /// Stops it like `stop` unless a file in it is open (its unmount
    /// answers busy): then it keeps running. Whether it stopped.
    fn release(&mut self) -> bool;
}

/// Starts `remote`'s mount at a path.
pub type Start = dyn Fn(&str, &Path) -> Result<Box<dyn Served>> + Send + Sync;

struct Slot {
    served: Option<Box<dyn Served>>,
    last: Instant,
    /// The jobs reading from it now (`Hold`s).
    users: usize,
}

type Shared = Arc<Mutex<Slot>>;

/// The mounts, one per account.
pub struct Mounts {
    root: PathBuf,
    idle: Duration,
    start: Box<Start>,
    slots: Mutex<HashMap<String, Shared>>,
}

impl Mounts {
    pub fn new(root: PathBuf, idle: Duration, start: Box<Start>) -> Mounts {
        Mounts { root, idle, start, slots: Mutex::default() }
    }

    fn slot(&self, remote: &str, now: Instant) -> Shared {
        Arc::clone(
            lock(&self.slots)
                .entry(remote.to_owned())
                .or_insert_with(|| Arc::new(Mutex::new(Slot { served: None, last: now, users: 0 }))),
        )
    }

    /// `remote`'s mount point, mounted: at once when it is, else once
    /// started (a second caller waits for the same start).
    pub fn mount(&self, remote: &str, now: Instant) -> Result<PathBuf> {
        let shared = self.slot(remote, now);
        let mut slot = lock(&shared);
        slot.last = now;
        let path = self.root.join(remote);
        if let Some(served) = slot.served.as_mut() {
            if served.alive() {
                return Ok(path);
            }
            served.stop();
            slot.served = None;
        }
        slot.served = Some((self.start)(remote, &path)?);
        Ok(path)
    }

    /// Marks `remote`'s mount as in use until the hold drops.
    pub fn hold(&self, remote: &str, now: Instant) -> Hold {
        let shared = self.slot(remote, now);
        lock(&shared).users += 1;
        Hold(shared)
    }

    /// Stops the mounts unused for `idle` at `now` (and those that died),
    /// skipping any a call or a job holds. One whose unmount answers busy
    /// keeps running and counts as used at `now`.
    pub fn reap(&self, now: Instant) {
        let slots: Vec<Shared> = lock(&self.slots).values().cloned().collect();
        for shared in slots {
            let Ok(mut slot) = shared.try_lock() else { continue };
            if slot.users > 0 {
                slot.last = now;
                continue;
            }
            let idle = now.saturating_duration_since(slot.last) >= self.idle;
            let Some(served) = slot.served.as_mut() else { continue };
            if !served.alive() {
                served.stop();
                slot.served = None;
            } else if idle && served.release() {
                slot.served = None;
            } else if idle {
                slot.last = now;
            }
        }
    }
}

/// A job reading from a mount: it is not stopped while held, and its idle
/// time starts when the hold drops.
pub struct Hold(Shared);

impl Drop for Hold {
    fn drop(&mut self) {
        let mut slot = lock(&self.0);
        slot.users -= 1;
        slot.last = Instant::now();
    }
}

mod paths;
pub use paths::*;
