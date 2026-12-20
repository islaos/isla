// The steps of a run: packed transfer and prune, guards, the copy or sync.

use super::*;

/// A packed backup's restic run, its stats in the state file.
pub(super) fn packed_transfer(id: &str, backup: &Backup, status: &mut Status) -> Ended {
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
pub(super) fn prune(id: &str, backup: &Backup, status: &mut Status) -> Result<()> {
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
pub(in super::super) fn guard(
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
pub(super) fn has_entries(dir: &Path) -> bool {
    std::fs::read_dir(dir).is_ok_and(|mut entries| entries.next().is_some())
}

/// Whether the plan removes files and leaves nothing in their place.
pub(super) fn wipes(plan: &Plan) -> bool {
    plan.delete > 0 && plan.copy == 0 && plan.unchanged == 0
}

/// The copy or sync itself, its stats in the state file.
pub(super) fn transfer(id: &str, backup: &Backup, manual: bool, status: &mut Status) -> Ended {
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
