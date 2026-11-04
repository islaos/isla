//! `isla-files drive run <id> [--manual]`: one backup run in the
//! foreground, one at a time per backup, writing its state file at most
//! once a second, and stopping (SIGTERM, SIGINT) as `idle` `stopped`. A
//! Mirror run needs a folder with something in it and does a dry run
//! first: it removes nothing when the folder has nothing left or, when
//! scheduled, when it would remove more than 50 files. A Packed run
//! needs a folder with something in it too, runs restic (packed/) and
//! prunes after it when due.

use std::path::Path;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::{Duration, Instant};

use anyhow::Result;
use chrono::{Local, TimeZone};

use super::super::config::{self, Backup, Mode};
use super::super::path::DrivePath;
use super::super::rclone::{self, Ended, Failure, PROGRESS_FLAGS};
use super::super::restic::Restic;
use super::edit::hostname;
use super::packed;
use super::plan::{Plan, plan, verb};
use super::schedule::next_local;
use super::state::{self, RunResult, Status};

/// The state file is written at most this often while running.
const WRITE_EVERY: Duration = Duration::from_secs(1);
/// Google's daily upload limit is retried this long after the run began.
const UPLOAD_LIMIT_WAIT: i64 = 24 * 60 * 60;
/// A scheduled Mirror run removing more than this stops for the user.
const MAX_DELETE: u64 = 50;

static STOP: AtomicBool = AtomicBool::new(false);

extern "C" fn on_signal(_: libc::c_int) {
    STOP.store(true, Ordering::SeqCst);
}

/// Turns SIGTERM and SIGINT into a stop of the run.
pub fn catch_signals() {
    let handler = on_signal as extern "C" fn(libc::c_int) as libc::sighandler_t;
    // SAFETY: the handler only stores to an atomic, which is signal safe.
    unsafe {
        libc::signal(libc::SIGTERM, handler);
        libc::signal(libc::SIGINT, handler);
    }
}

pub fn stop_asked() -> bool {
    STOP.load(Ordering::SeqCst)
}

/// rclone's arguments for a run started on `date` (YYYY-MM-DD).
pub fn run_args(backup: &Backup, manual: bool, date: &str) -> Vec<String> {
    let dest = DrivePath::new(&backup.remote, &backup.dest);
    let older = dest.parent().join(&format!("Older versions/{date}/{}", dest.name()));
    let mut args = vec![verb(backup.mode).to_owned(), backup.source.clone(), dest.target()];
    args.extend(PROGRESS_FLAGS.iter().map(|flag| flag.to_string()));
    args.extend(["--backup-dir".to_owned(), older.target()]);
    if backup.mode == Mode::Mirror && !manual {
        args.extend(["--max-delete".to_owned(), MAX_DELETE.to_string()]);
    }
    args
}

/// Runs backup `id`; returns at once when another run of it holds the
/// lock.
pub fn run(id: &str, manual: bool) -> Result<()> {
    let backup = config::load().backup(id)?.clone();
    let Some(_lock) = state::try_lock(id)? else {
        eprintln!("isla-files: backup {id} is already running");
        return Ok(());
    };
    catch_signals();
    let now = Local::now();
    let old = state::load(id);
    let mut status = Status {
        state: "running".into(),
        manual,
        started: now.timestamp(),
        last_success: old.last_success,
        last_prune: old.last_prune,
        next_run: old.next_run,
        ..Status::default()
    };
    state::save(id, &status)?;
    let ended = match guard(&backup, manual, &mut status, plan) {
        Some(ended) => ended,
        None if backup.mode == Mode::Packed => packed_transfer(id, &backup, &mut status),
        None => transfer(id, &backup, manual, &mut status),
    };
    end(&mut status, ended, &backup);
    status.next_run = next_local(&backup.daily);
    if config::load().backup(id).is_err() {
        // Removed while running: its state file goes with it.
        return Ok(());
    }
    state::save(id, &status)?;
    if backup.mode == Mode::Packed && status.state == "done" {
        prune(id, &backup, &mut status)?;
    }
    Ok(())
}

/// A packed backup's restic run, its stats in the state file.
fn packed_transfer(id: &str, backup: &Backup, status: &mut Status) -> Ended {
    let restic = match Restic::for_remote(&backup.remote) {
        Ok(restic) => restic,
        Err(failure) => return Ended::Failed(failure),
    };
    let mut written = Instant::now();
    let mut save = |status: &Status| {
        if written.elapsed() >= WRITE_EVERY {
            written = Instant::now();
            let _ = state::save(id, status);
        }
    };
    packed::transfer(&restic, backup, &hostname(), status, &mut save, &stop_asked)
}

/// The prune after a packed run that ended `done`, still under the lock,
/// with `lastPrune`, or why it failed, saved when it ran.
fn prune(id: &str, backup: &Backup, status: &mut Status) -> Result<()> {
    let Ok(restic) = Restic::for_remote(&backup.remote) else { return Ok(()) };
    let before = (status.last_prune, status.message.clone());
    packed::prune_if_due(&restic, backup, &hostname(), status, Local::now().timestamp(), &stop_asked);
    if (status.last_prune, &status.message) != (before.0, &before.1) && config::load().backup(id).is_ok() {
        state::save(id, status)?;
    }
    Ok(())
}

/// For a Mirror or a Packed run: its end when the source is missing or
/// empty. For a Mirror run also when the dry run would leave Drive
/// empty, when a scheduled run would remove more than `MAX_DELETE`
/// files (both with `wouldDelete` set), or when the dry run failed, so
/// the sync never starts; `None` to go on. A manual run skips the
/// threshold (the user saw the dry run), and `--max-delete` stays as a
/// second guard for files that show up between the dry run and a
/// scheduled sync.
pub(super) fn guard(
    backup: &Backup,
    manual: bool,
    status: &mut Status,
    dry_run: impl FnOnce(&Backup) -> Result<Plan, Failure>,
) -> Option<Ended> {
    if backup.mode == Mode::Copy {
        return None;
    }
    if !has_entries(Path::new(&backup.source)) {
        let message = format!("{} is empty or missing, so nothing in Drive was changed", backup.source);
        return Some(Ended::Failed(Failure::Error(message)));
    }
    if backup.mode == Mode::Packed {
        return None;
    }
    match dry_run(backup) {
        Ok(plan) if wipes(&plan) || (!manual && plan.delete > MAX_DELETE) => {
            status.would_delete = plan.delete;
            Some(Ended::Failed(Failure::TooManyDeletes))
        }
        Ok(_) => None,
        Err(failure) => Some(Ended::Failed(failure)),
    }
}

/// Whether `dir` is a directory with at least one entry.
fn has_entries(dir: &Path) -> bool {
    std::fs::read_dir(dir).is_ok_and(|mut entries| entries.next().is_some())
}

/// Whether the plan removes files and leaves nothing in their place.
fn wipes(plan: &Plan) -> bool {
    plan.delete > 0 && plan.copy == 0 && plan.unchanged == 0
}

/// The copy or sync itself, its stats in the state file.
fn transfer(id: &str, backup: &Backup, manual: bool, status: &mut Status) -> Ended {
    let date = Local.timestamp_opt(status.started, 0).single().unwrap_or_else(Local::now);
    let args = run_args(backup, manual, &date.format("%Y-%m-%d").to_string());
    let mut written = Instant::now();
    rclone::run_logged(
        &args,
        &mut |line| {
            if let Some(stats) = &line.stats {
                status.stats = stats.clone();
                if written.elapsed() >= WRITE_EVERY {
                    written = Instant::now();
                    let _ = state::save(id, status);
                }
            }
        },
        &stop_asked,
    )
}

/// The state a run leaves (a packed run's `result` is its summary's,
/// set as it ran).
pub(super) fn end(status: &mut Status, ended: Ended, backup: &Backup) {
    let now = Local::now().timestamp();
    status.finished = now;
    if backup.mode != Mode::Packed {
        status.result = RunResult {
            copied: status.stats.files,
            deleted: status.stats.deletes,
            bytes: status.stats.bytes,
        };
    }
    let (state, failure) = match ended {
        Ended::Done => {
            status.last_success = now;
            ("done", None)
        }
        Ended::Stopped => {
            status.reason = "stopped".into();
            ("idle", None)
        }
        Ended::Failed(failure @ (Failure::Offline | Failure::Locked)) => ("waiting", Some(failure)),
        Ended::Failed(Failure::UploadLimit) => {
            status.retry_at = status.started + UPLOAD_LIMIT_WAIT;
            ("waiting", Some(Failure::UploadLimit))
        }
        Ended::Failed(Failure::TooManyDeletes) => {
            if status.would_delete == 0 {
                status.would_delete = plan(backup).map_or(0, |plan| plan.delete);
            }
            ("failed", Some(Failure::TooManyDeletes))
        }
        Ended::Failed(failure) => ("failed", Some(failure)),
    };
    status.state = state.into();
    if let Some(failure) = failure {
        status.reason = failure.reason().into();
        status.message = failure.message().to_owned();
    }
}
