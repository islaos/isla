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

/// Holds the mounts `paths` are under, for a job reading from them.
pub fn hold(paths: &[PathBuf]) -> Vec<Hold> {
    let root = root();
    let remotes: BTreeSet<&str> = paths
        .iter()
        .filter_map(|path| path.strip_prefix(&root).ok()?.components().next()?.as_os_str().to_str())
        .collect();
    remotes.into_iter().map(|remote| GLOBAL.hold(remote, Instant::now())).collect()
}

/// Where the mounts live: `$XDG_RUNTIME_DIR/isla/packed`.
pub fn root() -> PathBuf {
    let runtime = std::env::var_os("XDG_RUNTIME_DIR").map(PathBuf::from).filter(|dir| dir.is_absolute());
    runtime
        .unwrap_or_else(|| PathBuf::from(format!("/run/user/{}", crate::fs::sys::uid())))
        .join("isla/packed")
}

/// Whether `path` is under the mounts (`thumbs` refuses it).
pub fn is_packed(path: &str) -> bool {
    Path::new(path).starts_with(root())
}

/// Whether a file system is mounted at `path` (a dead FUSE mount answers
/// ENOTCONN).
pub fn mounted(path: &Path) -> bool {
    match std::fs::metadata(path) {
        Err(e) => e.raw_os_error() == Some(libc::ENOTCONN),
        Ok(meta) => {
            let parent = path.parent().and_then(|parent| std::fs::metadata(parent).ok());
            parent.is_some_and(|parent| parent.dev() != meta.dev())
        }
    }
}

fn fusermount(args: &[&str], path: &Path) -> Command {
    let mut cmd = Command::new("fusermount3");
    cmd.args(args).arg(path).env("PATH", super::wrapped_path()).stdin(Stdio::null()).stdout(Stdio::null());
    cmd
}

/// Lazily unmounts `path` when something is mounted there.
pub fn unmount(path: &Path) {
    if mounted(path) {
        let _ = fusermount(&["-u", "-z"], path).stderr(Stdio::null()).status();
    }
}

/// Unmounts `path` unless a file in it is open; false when it is
/// (`fusermount3 -u` answered busy) and the mount stays.
pub fn unmount_unless_busy(path: &Path) -> bool {
    match fusermount(&["-u"], path).stderr(Stdio::piped()).output() {
        Ok(out) => out.status.success() || !says_busy(&String::from_utf8_lossy(&out.stderr)),
        Err(_) => true,
    }
}

/// Whether fusermount3's stderr says EBUSY.
pub fn says_busy(stderr: &str) -> bool {
    stderr.contains("Device or resource busy")
}

/// The mount point, unmounted and made (0700, as its parents Isla makes).
pub fn prepare(path: &Path) -> Result<()> {
    unmount(path);
    std::fs::DirBuilder::new().recursive(true).mode(0o700).create(path)?;
    Ok(())
}

static GLOBAL: LazyLock<Arc<Mounts>> = LazyLock::new(|| {
    let fake = std::env::var_os("ISLA_RESTIC_MOUNT_FAKE").is_some_and(|v| v == "1");
    let start: Box<Start> = if fake { Box::new(fake::start) } else { Box::new(serve::start) };
    let mounts = Arc::new(Mounts::new(root(), IDLE, start));
    let reaper = Arc::clone(&mounts);
    std::thread::spawn(move || {
        loop {
            std::thread::sleep(REAP_EVERY);
            reaper.reap(Instant::now());
        }
    });
    mounts
});

/// Unmounts what an earlier core left under the mounts (the core's start).
pub fn start() {
    std::thread::spawn(|| {
        let Ok(dir) = std::fs::read_dir(root()) else { return };
        dir.flatten().for_each(|entry| unmount(&entry.path()));
    });
}

/// Serves `drivePackedMount`; `Err(req)` for any other.
pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "drivePackedMount" => req.spawn(|r| {
            let remote = r.str("remote")?;
            if !valid_remote(&remote) || !super::super::remote::accounts().contains(&remote) {
                bail!("not an account: {remote}");
            }
            let path = GLOBAL.mount(&remote, Instant::now())?;
            Ok(json!({ "path": path }))
        }),
        _ => return Err(req),
    }
    Ok(())
}
