// Backups retried after a sign in, and the due run.

use super::*;

/// After `remote` signed in again: each of its backups that failed
/// signed out waits to run (`waiting`, reason "", `retryAt` now), so the
/// next `drive due` runs it with a scheduled run's guards.
pub fn resume_signed_out(remote: &str) {
    let now = Local::now().timestamp();
    for backup in config::load().backups.iter().filter(|b| b.remote == remote) {
        let Ok(Some(_lock)) = state::try_lock(&backup.id) else { continue };
        let mut status = state::load(&backup.id);
        if status.state == "failed" && status.reason == "signedOut" {
            status.state = "waiting".into();
            status.reason.clear();
            status.message.clear();
            status.retry_at = now;
            if let Err(e) = state::save(&backup.id, &status) {
                eprintln!("isla-files: backup {}: {e:#}", backup.id);
            }
        }
    }
}

/// `driveBackupPlan`'s `backup`: a saved backup's id, or a draft.
pub(super) fn draft_or_id(value: &Value) -> Result<Backup> {
    if let Some(id) = value.as_str() {
        return Ok(config::load().backup(id)?.clone());
    }
    let draft = Draft::parse(value)?;
    let config = config::load();
    let old = draft.id().map(|id| config.backup(id)).transpose()?;
    let accounts = super::super::remote::accounts();
    let scope = Scope {
        host: &edit::hostname(),
        accounts: &accounts,
        backups: &config.backups,
        packed: super::super::restic::available(),
    };
    draft.apply(old, &scope)
}

/// `isla-files drive due`: runs every due backup, one after another.
pub fn due() -> Result<()> {
    run::catch_signals();
    for backup in config::load().backups {
        if run::stop_asked() {
            break;
        }
        if schedule::is_due(&backup, &status(&backup), &Local::now())
            && let Err(e) = run::run(&backup.id, false)
        {
            eprintln!("isla-files: backup {}: {e:#}", backup.id);
        }
    }
    Ok(())
}
