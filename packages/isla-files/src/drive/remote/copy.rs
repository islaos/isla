//! Changing an account: `driveMkdir`, and `driveCopy`, a job that runs
//! `rclone copy` once per source with its stats as the job's progress;
//! neither writes into the packed backups' repository.

use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow, bail};
use serde_json::{Value, json};

use super::super::path::DrivePath;
use super::super::rclone::{self, Ended, LogLine, PROGRESS_FLAGS};
use super::super::restic::REPOSITORY_DIR;
use crate::fs::jobs::{self, Policy, Report, Run};
use crate::fs::names::check_name;

/// Fails for `dir` when it is, or is inside, the account's packed
/// repository: a file named like restic's own (`config`, `keys`) would
/// break every packed backup of the account.
pub fn refuse_repository(dir: &DrivePath) -> Result<()> {
    let inside =
        dir.path.strip_prefix(REPOSITORY_DIR).is_some_and(|rest| rest.is_empty() || rest.starts_with('/'));
    if inside {
        bail!("Drive folder {REPOSITORY_DIR} holds the packed backups");
    }
    Ok(())
}

/// `driveMkdir`: a folder `name` in `dir`.
pub fn mkdir(dir: &DrivePath, name: &str) -> Result<Value> {
    refuse_repository(dir)?;
    check_name(name)?;
    let target = dir.join(name);
    rclone::output(&["mkdir", &target.target()])?;
    super::cache::made_in(dir);
    Ok(json!({ "path": target.to_string() }))
}

/// Starts the `driveCopy` job; returns its id. However it ends, the
/// copies of the folders it wrote to are dropped before `done`.
pub fn start(sources: Vec<PathBuf>, dest: DrivePath) -> u64 {
    jobs::spawn("driveCopy", Policy::Replace, move |run| {
        let result = copy(run, &sources, &dest);
        let trees: Vec<DrivePath> = sources
            .iter()
            .filter(|source| source.is_dir())
            .filter_map(|source| source.file_name()?.to_str().map(|name| dest.join(name)))
            .collect();
        super::cache::copied(&dest, &trees);
        super::about::refresh(&dest.remote);
        result
    })
}

/// Bytes and files done by the sources copied so far, and the totals.
struct Tally {
    bytes: u64,
    files: u64,
    total_bytes: u64,
    total_files: u64,
}

fn copy(run: &mut Run, sources: &[PathBuf], dest: &DrivePath) -> Result<()> {
    let measured: Vec<(u64, u64)> = sources.iter().map(|path| jobs::measure(path)).collect();
    let mut tally = Tally {
        bytes: 0,
        files: 0,
        total_bytes: measured.iter().map(|m| m.0).sum(),
        total_files: measured.iter().map(|m| m.1).sum(),
    };
    let stop = run.cancel_check();
    for (source, (bytes, files)) in sources.iter().zip(measured) {
        run.stop()?;
        let name = source
            .file_name()
            .and_then(|n| n.to_str())
            .ok_or_else(|| anyhow!("bad name: {}", source.display()))?;
        let target = dest.join(name);
        let into = if source.is_dir() { &target } else { dest };
        let mut args = vec!["copy".to_owned(), source.to_string_lossy().into_owned(), into.target()];
        args.extend(PROGRESS_FLAGS.iter().map(|flag| flag.to_string()));
        let ended = rclone::run_logged(&args, &mut |line| progress(run, &tally, source, line), &stop);
        match ended {
            Ended::Done => {}
            Ended::Stopped => return run.stop(),
            Ended::Failed(failure) => return Err(failure.into()),
        }
        tally.bytes += bytes;
        tally.files += files;
        run.add_result(target.to_string());
    }
    Ok(())
}

/// A stats line as the job's progress.
fn progress(run: &mut Run, tally: &Tally, source: &Path, line: &LogLine) {
    let Some(stats) = &line.stats else { return };
    let current =
        stats.transferring.first().map_or_else(|| source.to_string_lossy().into_owned(), |t| t.name.clone());
    run.report(Report {
        bytes: tally.bytes + stats.bytes,
        total_bytes: tally.total_bytes.max(tally.bytes + stats.total_bytes),
        files: tally.files + stats.files,
        total_files: tally.total_files.max(tally.files + stats.total_files),
        current,
    });
}
