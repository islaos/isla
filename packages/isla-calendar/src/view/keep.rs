//! The live meeting activity kept across a helper restart, so a crash does
//! not bring dismissed or snoozed meetings back:
//! `$XDG_STATE_HOME/isla/calendar/live.json`, rewritten whole when it
//! changes; marks older than yesterday are pruned (Act::prune).

use std::path::{Path, PathBuf};

use super::act::Act;

/// None in fake mode: a fake world starts fresh (devReset restarts the
/// helper for that), and the sandbox shares `$HOME`; a sandbox test of the
/// restart sets `ISLA_CALENDAR_FAKE_KEEP=1`.
pub fn path() -> Option<PathBuf> {
    if crate::fake::enabled() && std::env::var_os("ISLA_CALENDAR_FAKE_KEEP").is_none() {
        return None;
    }
    let base = std::env::var_os("XDG_STATE_HOME")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .or_else(|| std::env::var_os("HOME").map(|home| PathBuf::from(home).join(".local/state")))?;
    Some(base.join("isla/calendar/live.json"))
}

/// The kept activity when it is from today or yesterday (local day
/// `day`), else a fresh one.
pub fn load(path: &Path, day: i64) -> Act {
    let kept = std::fs::read(path).ok().and_then(|bytes| serde_json::from_slice::<Act>(&bytes).ok());
    let mut act = kept.filter(|a| a.day >= day - 1).unwrap_or_default();
    act.day = day;
    act.prune();
    act
}

/// Writes `json` to a temporary file renamed over the kept one.
pub fn save(path: &Path, json: &str) {
    let tmp = path.with_extension("json.tmp");
    let write = path
        .parent()
        .map_or(Ok(()), std::fs::create_dir_all)
        .and_then(|()| std::fs::write(&tmp, json))
        .and_then(|()| std::fs::rename(&tmp, path));
    if let Err(error) = write {
        eprintln!("isla-calendar: writing {}: {error}", path.display());
    }
}
