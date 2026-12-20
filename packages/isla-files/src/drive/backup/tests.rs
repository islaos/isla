//! Tests of the backups: the due rules and next run, a run's rclone
//! arguments, guards and end state, dry run counts and the state file.

use chrono::{DateTime, FixedOffset, TimeZone};
use serde_json::json;

use super::super::config::{Backup, Mode};
use super::super::rclone::{Ended, Failure, LogLine};
use super::plan::Plan;
use super::run::{guard, run_args};
use super::schedule::{is_due, next_run, parse_daily};
use super::state::Status;

fn zone() -> FixedOffset {
    FixedOffset::west_opt(3 * 3600).unwrap()
}

fn at(day: u32, hour: u32, minute: u32) -> DateTime<FixedOffset> {
    zone().with_ymd_and_hms(2026, 11, day, hour, minute, 0).unwrap()
}

fn backup(mode: Mode, daily: &str) -> Backup {
    Backup {
        id: "k3f9".into(),
        source: "/home/u/Documents".into(),
        remote: "gdrive-pessoal".into(),
        dest: "Backup/desk/Documents".into(),
        mode,
        daily: daily.into(),
        created: at(1, 12, 0).timestamp(),
    }
}

fn status(state: &str, reason: &str, started: i64) -> Status {
    Status { state: state.into(), reason: reason.into(), started, ..Status::default() }
}

#[test]
fn runs_daily_once_after_its_time() {
    let b = backup(Mode::Copy, "03:00");
    // Made at noon on the 1st: not before 03:00 on the 2nd.
    assert!(!is_due(&b, &Status::default(), &at(1, 23, 0)));
    assert!(is_due(&b, &Status::default(), &at(2, 3, 0)));
    // Missed while asleep: runs on waking.
    let ran = status("done", "", at(2, 3, 1).timestamp());
    assert!(is_due(&b, &ran, &at(3, 9, 30)));
    // Not twice: started after today's 03:00.
    let today = status("done", "", at(3, 3, 0).timestamp());
    assert!(!is_due(&b, &today, &at(3, 3, 15)));
    assert!(!is_due(&b, &today, &at(3, 23, 59)));
    assert!(is_due(&b, &today, &at(4, 3, 0)));
    assert!(!is_due(&backup(Mode::Copy, ""), &today, &at(9, 3, 0)));
    assert!(is_due(&b, &status("failed", "error", at(2, 3, 0).timestamp()), &at(3, 3, 0)));
}

#[test]
fn retries_waiting_runs() {
    let b = backup(Mode::Copy, "03:00");
    let started = at(3, 3, 0).timestamp();
    assert!(is_due(&b, &status("waiting", "offline", started), &at(3, 3, 15)));
    let mut limited = status("waiting", "uploadLimit", started);
    limited.retry_at = started + 24 * 3600;
    assert!(!is_due(&b, &limited, &at(4, 2, 59)));
    // The daily time alone does not run it before `retryAt`.
    limited.retry_at = at(4, 5, 0).timestamp();
    assert!(!is_due(&b, &limited, &at(4, 4, 0)));
    assert!(is_due(&b, &limited, &at(4, 5, 0)));
    assert!(!is_due(&b, &status("running", "", started), &at(5, 3, 0)));
    assert!(!is_due(&b, &status("failed", "signedOut", started), &at(5, 3, 0)));
    assert!(!is_due(&b, &status("failed", "tooManyDeletes", started), &at(5, 3, 0)));
}

#[test]
fn computes_the_next_run() {
    assert_eq!(next_run("03:00", &at(3, 2, 0)), at(3, 3, 0).timestamp());
    assert_eq!(next_run("03:00", &at(3, 3, 0)), at(4, 3, 0).timestamp());
    assert_eq!(next_run("", &at(3, 3, 0)), 0);
    assert_eq!(parse_daily("23:59").map(|t| t.to_string()), Some("23:59:00".into()));
    for bad in ["", "3:00", "24:00", "03:60", "ab:cd"] {
        assert!(parse_daily(bad).is_none(), "{bad}");
    }
}

#[test]
fn builds_run_arguments() {
    let args = run_args(&backup(Mode::Copy, "03:00"), false, "2026-11-03");
    let text = args.join(" ");
    assert!(text.starts_with(
        "copy /home/u/Documents gdrive-pessoal:Backup/desk/Documents --use-json-log --stats 1s"
    ));
    assert!(text.contains("--stats-log-level NOTICE -v --drive-stop-on-upload-limit"));
    assert!(args.ends_with(&[
        "--backup-dir".into(),
        "gdrive-pessoal:Backup/desk/Older versions/2026-11-03/Documents".into()
    ]));
    let mirror = run_args(&backup(Mode::Mirror, "03:00"), false, "2026-11-03");
    assert_eq!(mirror[0], "sync");
    assert!(mirror.ends_with(&["--max-delete".into(), "50".into()]));
    assert!(!run_args(&backup(Mode::Mirror, "03:00"), true, "2026-11-03").contains(&"--max-delete".into()));
    let top = Backup { dest: "Documents".into(), ..backup(Mode::Copy, "") };
    assert!(
        run_args(&top, true, "2026-11-03")
            .contains(&"gdrive-pessoal:Older versions/2026-11-03/Documents".into())
    );
}

mod runs;
