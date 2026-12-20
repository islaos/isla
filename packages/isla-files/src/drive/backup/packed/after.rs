// What follows a packed run: the prune, and the dry run.

use super::*;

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
