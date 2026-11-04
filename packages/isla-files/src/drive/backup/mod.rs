//! Folders backed up to Drive: the backup commands, each backup's status
//! from its run's state file, whether packed backups can be made, the
//! retry after a sign in, and `isla-files drive due`.

mod edit;
#[cfg(test)]
mod edit_tests;
mod launch;
mod packed;
mod plan;
mod run;
mod schedule;
mod state;
#[cfg(test)]
mod tests;

use std::time::Duration;

use anyhow::{Result, anyhow};
use chrono::Local;
use serde_json::{Value, json};

use super::config::{self, Backup};
use crate::proto::{Handled, Req};
use edit::{Draft, Scope};
use state::Status;

pub use run::run;
pub use state::dir as state_dir;

/// How long removing a backup waits for its run to end.
const REMOVE_WAIT: Duration = Duration::from_secs(5);

/// Serves the backup commands; `Err(req)` for any other.
pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "driveBackups" => req.spawn(|_| {
            let backups: Vec<Value> = config::load().backups.iter().map(with_status).collect();
            Ok(json!({ "backups": backups, "packed": super::restic::available() }))
        }),
        "driveBackupSave" => req.spawn(|r| save(r.get("backup").ok_or_else(|| anyhow!("missing `backup`"))?)),
        "driveBackupRemove" => req.spawn(|r| remove(&saved_id(r)?)),
        "driveBackupPlan" => req.spawn(|r| {
            let backup = draft_or_id(r.get("backup").ok_or_else(|| anyhow!("missing `backup`"))?)?;
            let mut plan = serde_json::to_value(plan::plan(&backup)?)?;
            plan["dest"] = backup.dest.into();
            Ok(plan)
        }),
        "driveBackupRun" => req.spawn(|r| {
            let scheduled = r.get("scheduled").and_then(Value::as_bool).unwrap_or(false);
            launch::start(&saved_id(r)?, !scheduled).map(|_| json!({}))
        }),
        "driveBackupStop" => req.spawn(|r| launch::stop(&saved_id(r)?).map(|_| json!({}))),
        _ => return Err(req),
    }
    Ok(())
}

/// The `backup` argument naming a saved backup by id (`id` is the
/// request's own).
fn saved_id(req: &Req) -> Result<String> {
    let id = req.str("backup")?;
    config::load().backup(&id)?;
    Ok(id)
}

/// The backup's status as the island sees it: a run that died without
/// ending (the machine went down) reads as failed, and `nextRun` follows
/// the schedule as saved now.
fn status(backup: &Backup) -> Status {
    let mut status = state::load(&backup.id);
    if status.state == "running" && !state::running(&backup.id) {
        status.state = "failed".into();
        status.reason = "error".into();
        status.message = "The backup was interrupted".into();
    }
    status.next_run = schedule::next_local(&backup.daily);
    status
}

fn with_status(backup: &Backup) -> Value {
    let mut value = serde_json::to_value(backup).unwrap_or_default();
    value["status"] = serde_json::to_value(status(backup)).unwrap_or_default();
    value
}

/// When backup `id`'s last run ended, 0 for none.
pub fn finished(id: &str) -> i64 {
    state::load(id).finished
}

fn save(value: &Value) -> Result<Value> {
    let draft = Draft::parse(value)?;
    let host = edit::hostname();
    let accounts = super::remote::accounts();
    let now = Local::now().timestamp();
    let packed = super::restic::available();
    let backup = config::update(|config| edit::save(config, draft, &host, &accounts, packed, now))?;
    Ok(json!({ "backup": with_status(&backup) }))
}

/// Removes backup `id`, stopping its run and waiting for it to end (it
/// writes no state for a backup gone from the config) before its state
/// file and lock go.
fn remove(id: &str) -> Result<Value> {
    let _ = launch::stop(id);
    config::update(|config| {
        config.backup(id)?;
        config.backups.retain(|b| b.id != id);
        Ok(())
    })?;
    state::wait_unlocked(id, REMOVE_WAIT);
    state::remove(id);
    Ok(json!({}))
}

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
fn draft_or_id(value: &Value) -> Result<Backup> {
    if let Some(id) = value.as_str() {
        return Ok(config::load().backup(id)?.clone());
    }
    let draft = Draft::parse(value)?;
    let config = config::load();
    let old = draft.id().map(|id| config.backup(id)).transpose()?;
    let accounts = super::remote::accounts();
    let scope = Scope {
        host: &edit::hostname(),
        accounts: &accounts,
        backups: &config.backups,
        packed: super::restic::available(),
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
