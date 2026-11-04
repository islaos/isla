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

/// After a run that ended `done`: forgets the versions past those kept
/// and prunes the repository when the last prune is over `PRUNE_EVERY`
/// old, setting `lastPrune`; a failed prune leaves the run `done` with
/// why in `message`, and is tried again after the next run.
pub fn prune_if_due(
    restic: &Restic,
    backup: &Backup,
    host: &str,
    status: &mut Status,
    now: i64,
    stop: &dyn Fn() -> bool,
) {
    if now - status.last_prune <= PRUNE_EVERY {
        return;
    }
    let tag = tag(backup);
    let mut args = vec!["forget", "--tag", &tag, "--host", host];
    args.extend(KEEP);
    args.extend(["--prune", "--json"]);
    match unlocking(restic, || restic.run_json(&args, &mut |_| {}, stop)) {
        Ended::Done => status.last_prune = now,
        Ended::Stopped => eprintln!("isla-files: backup {}: prune stopped", backup.id),
        Ended::Failed(failure) => {
            eprintln!("isla-files: backup {}: prune failed: {failure}", backup.id);
            status.message = prune_failed(&failure);
        }
    }
}

/// A failed prune's `message`.
pub fn prune_failed(failure: &Failure) -> String {
    let why = match failure {
        Failure::Error(message) => message.as_str(),
        Failure::Locked => "another backup held the repository",
        Failure::Offline => "Drive could not be reached",
        Failure::SignedOut => "the account is signed out",
        _ => "restic stopped with an error",
    };
    format!("Old versions were not removed ({why}); this is tried again after the next backup.")
}

/// The dry run of `backup`: what a run would add. Without a repository
/// yet, every file of the folder.
pub fn plan(restic: &Restic, backup: &Backup, host: &str) -> Result<Plan, Failure> {
    if !restic.exists()? {
        let (bytes, files) = crate::fs::jobs::measure(Path::new(&backup.source));
        return Ok(Plan { copy: files, copy_bytes: bytes, ..Plan::default() });
    }
    let mut args = backup_args(backup, host);
    args.push("--dry-run".into());
    let mut summary = Summary::default();
    match restic.run_json(
        &args,
        &mut |out| {
            if let Out::Summary(done) = out {
                summary = done
            }
        },
        &|| false,
    ) {
        Ended::Done | Ended::Stopped => {}
        Ended::Failed(failure) => return Err(failure),
    }
    Ok(Plan {
        copy: summary.files_new + summary.files_changed,
        copy_bytes: summary.data_added,
        unchanged: summary.files_unmodified,
        ..Plan::default()
    })
}
