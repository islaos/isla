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

#[test]
fn counts_dry_runs() {
    let mut plan = Plan::default();
    for i in 0..25 {
        plan.note(&LogLine::parse(&format!(r#"{{"level":"notice","msg":"Skipped delete as --dry-run is set","object":"old/{i}.txt","size":5,"skipped":"delete"}}"#)));
    }
    plan.note(&LogLine::parse(r#"{"level":"notice","msg":"Skipped copy as --dry-run is set (size 1Ki)","object":"a","size":1024,"skipped":"copy"}"#));
    plan.note(&LogLine::parse(r#"{"level":"notice","msg":"Skipped make directory as --dry-run is set","object":"d","skipped":"make directory"}"#));
    assert_eq!((plan.copy, plan.copy_bytes, plan.delete, plan.deletes.len()), (1, 1024, 25, 20));
    assert_eq!(plan.deletes[0], "old/0.txt");
    let wire = serde_json::to_value(&plan).unwrap();
    assert_eq!((wire["copyBytes"].as_u64(), wire["unchanged"].as_u64()), (Some(1024), Some(0)));
}

#[test]
fn guards_mirrors_with_a_dry_run() {
    let dir = tempfile::tempdir().unwrap();
    std::fs::write(dir.path().join("a.txt"), "a").unwrap();
    let plan =
        |delete, copy, unchanged| move |_: &Backup| Ok(Plan { delete, copy, unchanged, ..Plan::default() });
    let source = dir.path().display().to_string();
    let mirror = Backup { source: source.clone(), ..backup(Mode::Mirror, "03:00") };
    let mut status = Status::default();
    let too_many = Some(Ended::Failed(Failure::TooManyDeletes));
    assert_eq!(guard(&mirror, false, &mut status, plan(60, 0, 1)), too_many);
    assert_eq!(status.would_delete, 60);
    assert_eq!(guard(&mirror, false, &mut Status::default(), plan(50, 0, 1)), None);
    let offline = guard(&mirror, false, &mut Status::default(), |_| Err(Failure::Offline));
    assert_eq!(offline, Some(Ended::Failed(Failure::Offline)));
    // Manual runs showed their dry run already: no threshold.
    assert_eq!(guard(&mirror, true, &mut Status::default(), plan(60, 0, 1)), None);
    // Nothing left in the folder: never, manual or not.
    for manual in [false, true] {
        let mut status = Status::default();
        assert_eq!(guard(&mirror, manual, &mut status, plan(3, 0, 0)), too_many);
        assert_eq!(status.would_delete, 3);
    }
    assert_eq!(guard(&mirror, false, &mut Status::default(), plan(3, 1, 0)), None);
    // An empty or missing source never gets as far as the dry run.
    let never = |_: &Backup| -> Result<Plan, Failure> { panic!("no dry run") };
    let empty = tempfile::tempdir().unwrap();
    for gone in [empty.path().display().to_string(), format!("{source}/missing")] {
        let ended =
            guard(&Backup { source: gone.clone(), ..mirror.clone() }, true, &mut Status::default(), never);
        let message = format!("{gone} is empty or missing, so nothing in Drive was changed");
        assert_eq!(ended, Some(Ended::Failed(Failure::Error(message))));
    }
    // Copy never removes.
    assert_eq!(guard(&backup(Mode::Copy, "03:00"), false, &mut Status::default(), never), None);
}

#[test]
fn ends_runs_in_their_states() {
    let b = backup(Mode::Copy, "03:00");
    let end = |ended| {
        let mut status = Status { state: "running".into(), started: 1000, ..Status::default() };
        status.stats.files = 3;
        super::run::end(&mut status, ended, &b);
        status
    };
    let done = end(Ended::Done);
    assert_eq!((done.state.as_str(), done.result.copied), ("done", 3));
    assert!(done.last_success > 0 && done.last_success == done.finished);
    let stopped = end(Ended::Stopped);
    assert_eq!(
        (stopped.state.as_str(), stopped.reason.as_str(), stopped.last_success),
        ("idle", "stopped", 0)
    );
    let limit = end(Ended::Failed(Failure::UploadLimit));
    assert_eq!(
        (limit.state.as_str(), limit.reason.as_str(), limit.retry_at),
        ("waiting", "uploadLimit", 1000 + 86400)
    );
    let offline = end(Ended::Failed(Failure::Offline));
    assert_eq!((offline.state.as_str(), offline.reason.as_str()), ("waiting", "offline"));
    let failed = end(Ended::Failed(Failure::Error("boom".into())));
    assert_eq!(
        (failed.state.as_str(), failed.reason.as_str(), failed.message.as_str()),
        ("failed", "error", "boom")
    );
    let signed_out = end(Ended::Failed(Failure::SignedOut));
    assert_eq!((signed_out.state.as_str(), signed_out.reason.as_str()), ("failed", "signedOut"));
}

#[test]
fn state_files_have_the_status_shape() {
    let wire = serde_json::to_value(Status::default()).unwrap();
    for key in [
        "state",
        "reason",
        "message",
        "manual",
        "started",
        "finished",
        "lastSuccess",
        "retryAt",
        "nextRun",
        "wouldDelete",
        "stats",
        "result",
    ] {
        assert!(wire.get(key).is_some(), "{key}");
    }
    assert_eq!(wire["state"], "idle");
    assert_eq!(wire["result"], json!({ "copied": 0, "deleted": 0, "bytes": 0 }));
    assert_eq!(wire["stats"]["transferring"], json!([]));
    let back: Status = serde_json::from_value(wire).unwrap();
    assert_eq!(back, Status::default());
    // Old or partial files read with defaults.
    let partial: Status = serde_json::from_value(json!({ "state": "done", "lastSuccess": 5 })).unwrap();
    assert_eq!((partial.state.as_str(), partial.last_success, partial.reason.as_str()), ("done", 5, ""));
}
