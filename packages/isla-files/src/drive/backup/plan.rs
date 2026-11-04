//! `driveBackupPlan`: what a run would do, from rclone's dry run (copies
//! with their bytes, removals with the first of their paths, and the
//! folder's files it leaves alone), or restic's for a packed backup.

use std::path::Path;

use serde::Serialize;

use super::super::config::{Backup, Mode};
use super::super::path::DrivePath;
use super::super::rclone::{self, Ended, Failure, LogLine};
use super::super::restic::Restic;

/// Removals listed by path in a plan.
const LISTED_DELETES: usize = 20;

#[derive(Serialize, Default, Debug, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct Plan {
    pub copy: u64,
    pub copy_bytes: u64,
    pub delete: u64,
    pub unchanged: u64,
    pub deletes: Vec<String>,
}

impl Plan {
    /// Counts one dry run line.
    pub fn note(&mut self, line: &LogLine) {
        match line.skipped() {
            "copy" => {
                self.copy += 1;
                self.copy_bytes += line.size();
            }
            "delete" => {
                self.delete += 1;
                if self.deletes.len() < LISTED_DELETES {
                    self.deletes.push(line.object().to_owned());
                }
            }
            _ => {}
        }
    }
}

/// rclone's `copy` or `sync`, for the backup's mode (a packed backup
/// runs restic, never rclone).
pub fn verb(mode: Mode) -> &'static str {
    match mode {
        Mode::Copy | Mode::Packed => "copy",
        Mode::Mirror => "sync",
    }
}

/// The dry run of `backup`.
pub fn plan(backup: &Backup) -> Result<Plan, Failure> {
    if backup.mode == Mode::Packed {
        let restic = Restic::for_remote(&backup.remote)?;
        return super::packed::plan(&restic, backup, &super::edit::hostname());
    }
    let target = DrivePath::new(&backup.remote, &backup.dest).target();
    let args = [verb(backup.mode), &backup.source, &target, "--dry-run", "--use-json-log", "-v"];
    let mut plan = Plan::default();
    match rclone::run_logged(&args, &mut |line| plan.note(line), &|| false) {
        Ended::Done | Ended::Stopped => {}
        Ended::Failed(failure) => return Err(failure),
    }
    let (_, listed) = crate::fs::jobs::measure(Path::new(&backup.source));
    plan.unchanged = listed.saturating_sub(plan.copy);
    Ok(plan)
}
