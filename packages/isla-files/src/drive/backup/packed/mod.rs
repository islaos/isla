//! Packed backups (PROTOCOL.md, "Packed backups"): a run as `restic
//! backup` into the account's repository (made on first use), its
//! progress and result, the prune every 7 days, both tried once more
//! after `restic unlock` when the repository is locked, and the dry run
//! of `driveBackupPlan`.

#[cfg(test)]
mod tests;

use std::path::Path;
use std::time::Instant;

use super::super::config::Backup;
use super::super::rclone::{Ended, Failure};
use super::super::restic::Restic;
use super::super::restic::json::{self, Out, Summary};
use super::plan::Plan;
use super::state::{RunResult, Status};

/// Old snapshots are forgotten and pruned this often (seconds).
pub const PRUNE_EVERY: i64 = 7 * 24 * 60 * 60;
/// The versions a prune keeps.
const KEEP: &[&str] = &["--keep-daily", "7", "--keep-weekly", "4", "--keep-monthly", "12"];

/// The tag of the backup's snapshots.
pub fn tag(backup: &Backup) -> String {
    format!("isla-{}", backup.id)
}

/// `restic backup`'s arguments for `backup` from machine `host`.
pub fn backup_args(backup: &Backup, host: &str) -> Vec<String> {
    let tag = tag(backup);
    ["backup", &backup.source, "--tag", &tag, "--host", host, "--json", "--exclude-caches"]
        .map(str::to_owned)
        .to_vec()
}

/// What a summary says the run did.
pub fn result(summary: &Summary) -> RunResult {
    RunResult { copied: summary.files_new + summary.files_changed, deleted: 0, bytes: summary.data_added }
}

/// Runs `attempt`; when the repository is locked, removes its stale locks
/// (a run killed, or cut off while it removed its lock, leaves one that
/// would block every later run) and runs it once more.
fn unlocking(restic: &Restic, mut attempt: impl FnMut() -> Ended) -> Ended {
    match attempt() {
        Ended::Failed(Failure::Locked) => {
            restic.unlock();
            attempt()
        }
        ended => ended,
    }
}

/// The backup itself: the repository made when missing, then `restic
/// backup`, its progress in `status.stats` (handed to `save` on each
/// status line) and its summary in `status.result`.
pub fn transfer(
    restic: &Restic,
    backup: &Backup,
    host: &str,
    status: &mut Status,
    save: &mut dyn FnMut(&Status),
    stop: &dyn Fn() -> bool,
) -> Ended {
    if let Err(failure) = restic.ensure() {
        return Ended::Failed(failure);
    }
    let began = Instant::now();
    let mut summary = None;
    let args = backup_args(backup, host);
    let ended = unlocking(restic, || {
        restic.run_json(
            &args,
            &mut |out| match out {
                Out::Status(line) => {
                    status.stats = json::stats(&line, &backup.source, began.elapsed().as_secs_f64());
                    save(status);
                }
                Out::Summary(done) => summary = Some(done),
                Out::Other => {}
            },
            stop,
        )
    });
    if let Some(summary) = summary {
        status.result = result(&summary);
    }
    ended
}

mod after;
pub use after::*;
