// Tests of run arguments, dry runs, guards, end states and the state file.

use super::*;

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
        super::super::run::end(&mut status, ended, &b);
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
