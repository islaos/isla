//! `driveBackupRun` and `driveBackupStop`: starting `isla-files drive run
//! <id> [--manual]` as its own process (a transient systemd user unit,
//! else detached with setsid) and signalling a running one.

use std::os::unix::process::CommandExt;
use std::path::Path;
use std::process::{Command, Stdio};
use std::time::Duration;

use anyhow::{Context, Result};

use super::state;

/// The environment a run needs from ours: the user manager has its own.
const PASSED_ENV: &[&str] = &[
    "PATH",
    "ISLA_RCLONE",
    "RCLONE_CONFIG",
    "XDG_CONFIG_HOME",
    "XDG_STATE_HOME",
    "XDG_CACHE_HOME",
    "ISLA_RESTIC",
    "ISLA_RESTIC_LOCAL",
    "ISLA_RESTIC_PASSWORD_FILE",
];

fn user_manager() -> bool {
    std::env::var_os("XDG_RUNTIME_DIR").is_some_and(|dir| Path::new(&dir).join("systemd/private").exists())
}

fn quiet(mut cmd: Command) -> Command {
    cmd.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).current_dir(crate::entry::home());
    cmd
}

/// Starts a run of backup `id` that outlives the island: manual, or with
/// a scheduled run's guards.
pub fn start(id: &str, manual: bool) -> Result<()> {
    let exe = std::env::current_exe().context("cannot find isla-files")?;
    let run_args: &[&str] = if manual { &["drive", "run", id, "--manual"] } else { &["drive", "run", id] };
    if user_manager() {
        let mut cmd = quiet(Command::new("systemd-run"));
        cmd.args(["--user", &format!("--unit=isla-drive-backup-{id}"), "--collect", "--quiet"]);
        for key in PASSED_ENV {
            if let Some(value) = std::env::var_os(key) {
                let mut arg = std::ffi::OsString::from(format!("--setenv={key}="));
                arg.push(value);
                cmd.arg(arg);
            }
        }
        if cmd.arg("--").arg(&exe).args(run_args).status().is_ok_and(|s| s.success()) {
            return Ok(());
        }
    }
    let mut cmd = quiet(Command::new(&exe));
    cmd.args(run_args);
    // SAFETY: setsid is async-signal-safe; it detaches the run from the
    // island's session so it survives the island.
    unsafe {
        cmd.pre_exec(|| {
            libc::setsid();
            Ok(())
        });
    }
    let mut child = cmd.spawn().context("cannot start the backup")?;
    std::thread::spawn(move || child.wait());
    Ok(())
}

/// Stops backup `id`: its run ends `idle` `stopped`. A backup waiting
/// to retry is set to that at once, under its lock, so `due` leaves it;
/// when a run holds the lock, that run is signalled.
pub fn stop(id: &str) -> Result<()> {
    let Some(_lock) = state::try_lock(id)? else {
        signal(id);
        return Ok(());
    };
    let mut status = state::load(id);
    if status.state == "waiting" {
        status.state = "idle".into();
        status.reason = "stopped".into();
        status.retry_at = 0;
        state::save(id, &status)?;
    }
    Ok(())
}

/// Sends SIGTERM to the run holding backup `id`'s lock, waiting a moment
/// for a run that just took it to write its pid.
fn signal(id: &str) {
    let ours = std::process::id() as i32;
    for _ in 0..20 {
        match state::running_pid(id) {
            Some(pid) if pid != ours => {
                // SAFETY: plain syscall; the pid holds the backup's lock.
                unsafe { libc::kill(pid, libc::SIGTERM) };
                return;
            }
            _ if !state::running(id) => return,
            _ => std::thread::sleep(Duration::from_millis(50)),
        }
    }
}
