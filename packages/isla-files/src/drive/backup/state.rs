//! A backup's run state, `$XDG_STATE_HOME/isla/drive/<id>.json` (the
//! Status of PROTOCOL.md), and the lock beside it (`.<id>.lock`, holding
//! the running process's pid) that keeps runs one at a time.

use std::fs::File;
use std::io::{Read, Write};
use std::os::fd::AsRawFd;
use std::os::unix::fs::OpenOptionsExt;
use std::path::PathBuf;

use anyhow::Result;
use serde::{Deserialize, Serialize};

use super::super::rclone::Stats;
use crate::fs::sys;

/// What the last run did.
#[derive(Serialize, Deserialize, Default, Clone, Debug, PartialEq)]
#[serde(default)]
pub struct RunResult {
    pub copied: u64,
    pub deleted: u64,
    pub bytes: u64,
}

#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
#[serde(default, rename_all = "camelCase")]
pub struct Status {
    /// `idle`, `running`, `waiting`, `done` or `failed`.
    pub state: String,
    /// "", `stopped`, `offline`, `uploadLimit`, `signedOut`,
    /// `tooManyDeletes`, `locked` or `error`.
    pub reason: String,
    pub message: String,
    pub manual: bool,
    pub started: i64,
    pub finished: i64,
    pub last_success: i64,
    pub retry_at: i64,
    pub next_run: i64,
    pub would_delete: u64,
    /// A packed backup's last prune, 0 for none.
    pub last_prune: i64,
    pub stats: Stats,
    pub result: RunResult,
}

impl Default for Status {
    fn default() -> Status {
        Status {
            state: "idle".into(),
            reason: String::new(),
            message: String::new(),
            manual: false,
            started: 0,
            finished: 0,
            last_success: 0,
            retry_at: 0,
            next_run: 0,
            would_delete: 0,
            last_prune: 0,
            stats: Stats::default(),
            result: RunResult::default(),
        }
    }
}

pub fn dir() -> PathBuf {
    sys::state_home().join("isla/drive")
}

pub fn file(id: &str) -> PathBuf {
    dir().join(format!("{id}.json"))
}

fn lock_file(id: &str) -> PathBuf {
    dir().join(format!(".{id}.lock"))
}

/// The state file as written; idle when there is none.
pub fn load(id: &str) -> Status {
    std::fs::read(file(id)).ok().and_then(|bytes| serde_json::from_slice(&bytes).ok()).unwrap_or_default()
}

pub fn save(id: &str, status: &Status) -> Result<()> {
    crate::fs::recents::write_atomic(&file(id), &serde_json::to_vec_pretty(status)?, 0o600)
}

/// Removes a backup's state file and lock.
pub fn remove(id: &str) {
    let _ = std::fs::remove_file(file(id));
    let _ = std::fs::remove_file(lock_file(id));
}

fn flock(file: &File, op: i32) -> bool {
    // SAFETY: plain syscall on a descriptor we own.
    unsafe { libc::flock(file.as_raw_fd(), op | libc::LOCK_NB) == 0 }
}

/// Takes the backup's run lock and writes our pid in it; `None` when a
/// run holds it. Held until the file is dropped.
pub fn try_lock(id: &str) -> Result<Option<File>> {
    std::fs::create_dir_all(dir())?;
    let path = lock_file(id);
    let mut file = std::fs::OpenOptions::new()
        .read(true)
        .write(true)
        .create(true)
        .truncate(false)
        .mode(0o600)
        .open(&path)?;
    if !flock(&file, libc::LOCK_EX) {
        return Ok(None);
    }
    file.set_len(0)?;
    write!(file, "{}", std::process::id())?;
    Ok(Some(file))
}

/// Whether a run holds backup `id`'s lock.
pub fn running(id: &str) -> bool {
    let Ok(file) = File::open(lock_file(id)) else { return false };
    if flock(&file, libc::LOCK_SH) {
        // SAFETY: releases the lock just taken on our own descriptor.
        unsafe { libc::flock(file.as_raw_fd(), libc::LOCK_UN) };
        return false;
    }
    true
}

/// Waits up to `limit` for the run holding backup `id`'s lock to end.
pub fn wait_unlocked(id: &str, limit: std::time::Duration) {
    let deadline = std::time::Instant::now() + limit;
    while running(id) && std::time::Instant::now() < deadline {
        std::thread::sleep(std::time::Duration::from_millis(50));
    }
}

/// The pid of the run holding the backup's lock, if one runs.
pub fn running_pid(id: &str) -> Option<i32> {
    if !running(id) {
        return None;
    }
    let mut text = String::new();
    File::open(lock_file(id)).ok()?.read_to_string(&mut text).ok()?;
    text.trim().parse().ok().filter(|pid| *pid > 0)
}
