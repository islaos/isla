//! The systemd user scope the sandbox runs in: probed once, then retried after a backoff.
//!
//! The wallpaper player's (isla-native's scope.cpp, the same semantics in
//! Rust): bubblewrap starts under `systemd-run --user --scope` with
//! `MemoryMax=1G`, `MemorySwapMax=0`, `CPUQuota=200%` and `TasksMax=64`, so a
//! tool's memory, tasks and processor time are charged to a cgroup of its own,
//! never the island's. The scope is probed by running `true` in one; until
//! that first answer no tool starts (the probe runs under the lock the
//! workers wait on). Without a user manager (an isla-sandbox, no systemd)
//! or after a failed probe, tools run in bubblewrap alone, with the jail's
//! rlimits, and the core logs it once per answer. A failed probe is tried
//! again after 1 minute, doubling up to 15; without a user manager never.

use std::ffi::OsString;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::Mutex;
use std::time::{Duration, Instant};

/// The player's, plus `--expand-environment=no`: systemd-run (254 and
/// newer) would otherwise fill `$VAR` and `${VAR}` in the tool's arguments
/// from the core's environment. An older systemd-run refuses the option,
/// so its probe fails and tools run in bubblewrap alone.
const ARGS: [&str; 14] = [
    "--user",
    "--scope",
    "--quiet",
    "--collect",
    "--expand-environment=no",
    "-p",
    "MemoryMax=1G",
    "-p",
    "MemorySwapMax=0",
    "-p",
    "CPUQuota=200%",
    "-p",
    "TasksMax=64",
    "--",
];
const FIRST_RETRY: Duration = Duration::from_secs(60);
const LAST_RETRY: Duration = Duration::from_secs(15 * 60);
const PROBE_TIMEOUT: Duration = Duration::from_secs(3);

/// The probe's last answer: `run` is systemd-run while the scope works.
struct State {
    decided: bool,
    never: bool,
    run: Option<PathBuf>,
    since: Option<Instant>,
    retry: Duration,
}

static STATE: Mutex<State> =
    Mutex::new(State { decided: false, never: false, run: None, since: None, retry: FIRST_RETRY });

/// systemd-run and its arguments, ending in `--`, or nothing: bubblewrap
/// alone. The first call probes (the others wait for it); a failed probe
/// whose backoff has passed is run again here.
pub(super) fn prefix() -> Vec<OsString> {
    let mut state = STATE.lock().unwrap_or_else(|e| e.into_inner());
    let due = state.decided
        && state.run.is_none()
        && !state.never
        && state.since.is_some_and(|since| since.elapsed() >= state.retry);
    if !state.decided || due {
        decide(&mut state);
    }
    match &state.run {
        Some(run) => std::iter::once(run.clone().into_os_string()).chain(ARGS.map(OsString::from)).collect(),
        None => Vec::new(),
    }
}

fn decide(state: &mut State) {
    let run = super::on_path("systemd-run");
    let manager = std::env::var_os("XDG_RUNTIME_DIR").map(|dir| Path::new(&dir).join("systemd/private"));
    let never = if std::env::var_os("ISLA_SANDBOX_OWNED").is_some() {
        Some("isla-sandbox has no user manager")
    } else if run.is_none() || !manager.is_some_and(|m| m.exists()) {
        Some("no systemd user manager")
    } else {
        None
    };
    let answer = match (never, run) {
        (Some(why), _) => Err(why),
        (None, Some(run)) if probe(&run) => Ok(run),
        _ => Err("systemd-run could not create the scope"),
    };
    let failed_again = state.decided && answer.is_err();
    state.decided = true;
    state.never = never.is_some();
    state.since = Some(Instant::now());
    state.retry = if answer.is_ok() {
        FIRST_RETRY
    } else if failed_again {
        (state.retry * 2).min(LAST_RETRY)
    } else {
        state.retry
    };
    if let Err(why) = &answer {
        eprintln!(
            "isla-files: thumbnail tools run without the scope's memory and CPU limits ({why}); rlimits still apply"
        );
    }
    state.run = answer.ok();
}

/// Whether `systemd-run ARGS true` makes a scope within `PROBE_TIMEOUT`.
fn probe(run: &Path) -> bool {
    let child = Command::new(run)
        .args(ARGS)
        .arg("true")
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn();
    let Ok(mut child) = child else { return false };
    let start = Instant::now();
    loop {
        match child.try_wait() {
            Ok(Some(status)) => return status.success(),
            Ok(None) if start.elapsed() < PROBE_TIMEOUT => std::thread::sleep(Duration::from_millis(10)),
            _ => {
                let _ = child.kill();
                let _ = child.wait();
                return false;
            }
        }
    }
}
