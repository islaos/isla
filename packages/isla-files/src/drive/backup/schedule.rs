//! When backups run: the next daily time (local time), and which backups
//! `isla-files drive due` runs now.

use chrono::{DateTime, Duration, Local, NaiveDate, NaiveTime, TimeZone};

use super::super::config::Backup;
use super::state::Status;

/// "HH:MM" as a time of day; `None` for "" (only when asked) or nonsense.
pub fn parse_daily(daily: &str) -> Option<NaiveTime> {
    let (hours, minutes) = daily.split_once(':')?;
    if hours.len() != 2 || minutes.len() != 2 {
        return None;
    }
    NaiveTime::from_hms_opt(hours.parse().ok()?, minutes.parse().ok()?, 0)
}

/// `date` at `time` in local time, as Unix seconds; a time the clocks
/// skip (summer time) counts an hour later.
fn at<Tz: TimeZone>(zone: &Tz, date: NaiveDate, time: NaiveTime) -> i64 {
    let naive = date.and_time(time);
    zone.from_local_datetime(&naive)
        .earliest()
        .or_else(|| zone.from_local_datetime(&(naive + Duration::hours(1))).earliest())
        .map_or_else(|| naive.and_utc().timestamp(), |t| t.timestamp())
}

/// The last daily time at or before `now`.
fn last_time<Tz: TimeZone>(time: NaiveTime, now: &DateTime<Tz>) -> i64 {
    let today = now.date_naive();
    let point = at(&now.timezone(), today, time);
    if point <= now.timestamp() { point } else { at(&now.timezone(), today - Duration::days(1), time) }
}

/// The next scheduled run after `now`, 0 when only when asked.
pub fn next_run<Tz: TimeZone>(daily: &str, now: &DateTime<Tz>) -> i64 {
    let Some(time) = parse_daily(daily) else { return 0 };
    let today = now.date_naive();
    let point = at(&now.timezone(), today, time);
    if point > now.timestamp() { point } else { at(&now.timezone(), today + Duration::days(1), time) }
}

/// Whether `drive due` runs the backup now: it waits for the internet or
/// for a packed repository another restic locked, its `retryAt` passed,
/// or its daily time passed since its last start (or since it was made,
/// for one never run). A failure only the user fixes (signed out, too
/// many deletes) waits for them; a run waiting for Google's limit waits
/// for its `retryAt`.
pub fn is_due<Tz: TimeZone>(backup: &Backup, status: &Status, now: &DateTime<Tz>) -> bool {
    match (status.state.as_str(), status.reason.as_str()) {
        ("running", _) => return false,
        ("waiting", "offline" | "locked") => return true,
        ("failed", "signedOut" | "tooManyDeletes") => return false,
        _ => {}
    }
    if status.retry_at > 0 {
        return now.timestamp() >= status.retry_at;
    }
    let Some(time) = parse_daily(&backup.daily) else { return false };
    last_time(time, now) > status.started.max(backup.created)
}

/// `next_run` in local time.
pub fn next_local(daily: &str) -> i64 {
    next_run(daily, &Local::now())
}
