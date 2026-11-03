//! Signing in: `driveConnect` (a new remote named from its label, its
//! section written into rclone.conf with the OAuth client of an existing
//! drive remote, then `rclone config reconnect`) and `driveReconnect`,
//! both through the browser, and their cancel, which waits for the old
//! sign in to end.

use std::collections::HashMap;
use std::io::{BufRead, BufReader};
use std::process::{Child, Stdio};
use std::sync::{Condvar, LazyLock, Mutex};
use std::time::{Duration, Instant};

use anyhow::{Result, bail};
use serde_json::{Value, json};

use super::super::config::{self, Account};
use super::super::path::valid_remote;
use super::super::rclone::{self, LogLine, classify};
use crate::fs::sys::lock;

/// A sign in in progress: rclone's pid, whether it makes a new remote,
/// and whether the user cancelled it.
struct SignIn {
    pid: u32,
    fresh: bool,
    cancelled: bool,
}

static SIGNING_IN: LazyLock<Mutex<HashMap<String, SignIn>>> = LazyLock::new(Default::default);
/// Signalled when a sign in ends (its entry leaves `SIGNING_IN`).
static ENDED: Condvar = Condvar::new();
/// How long a cancel waits for the sign in to end.
const CANCEL_WAIT: Duration = Duration::from_secs(5);

/// `gdrive-<label in lower case, spaces as ->`, made unique among
/// `taken` with `-2`, `-3`; characters rclone refuses in a name are left
/// out.
pub(super) fn remote_name(label: &str, taken: &[String]) -> String {
    let slug: String = label
        .trim()
        .to_lowercase()
        .chars()
        .map(|c| if c.is_whitespace() { '-' } else { c })
        .filter(|c| c.is_alphanumeric() || matches!(c, '-' | '_' | '.' | '@' | '+'))
        .collect();
    let slug = slug.trim_matches('-');
    let base = if slug.is_empty() { "gdrive".to_owned() } else { format!("gdrive-{slug}") };
    let free = |name: &String| !taken.iter().any(|t| t.eq_ignore_ascii_case(name));
    std::iter::once(base.clone()).chain((2..).map(|n| format!("{base}-{n}"))).find(free).expect("endless")
}

/// The OAuth client (`client_id`, `client_secret`) of the first drive
/// remote that has one, in `rclone config dump` output.
pub(super) fn client_of(dump: &Value) -> Option<(String, String)> {
    dump.as_object()?.values().find_map(|remote| {
        let text = |key: &str| remote[key].as_str().filter(|v| !v.is_empty()).map(str::to_owned);
        (remote["type"] == "drive").then(|| text("client_id").zip(text("client_secret"))).flatten()
    })
}

/// `driveConnect`: saves the label and the remote's section, then signs
/// in to it.
pub fn connect(label: &str) -> Result<Value> {
    let label = label.trim();
    if label.is_empty() {
        bail!("the account needs a label");
    }
    let taken: Vec<String> = super::accounts::remotes().into_iter().map(|(name, _)| name).collect();
    let name = remote_name(label, &taken);
    config::update(|config| {
        config.accounts.insert(name.clone(), Account { label: label.to_owned() });
        Ok(())
    })?;
    let dump = rclone::output(&["config", "dump"]).ok().and_then(|text| serde_json::from_str(&text).ok());
    super::accounts::add_section(&name, dump.as_ref().and_then(client_of).as_ref())?;
    if let Err(e) = sign_in(&name, &reconnect_args(&name), true) {
        forget_remote(&name);
        return Err(e);
    }
    Ok(json!({ "remote": name }))
}

fn reconnect_args(remote: &str) -> Vec<String> {
    vec!["config".into(), "reconnect".into(), format!("{remote}:"), "--auto-confirm".into()]
}

/// `driveReconnect`: a new sign in for an existing remote.
pub fn reconnect(remote: &str) -> Result<Value> {
    if !valid_remote(remote) {
        bail!("not an account: {remote}");
    }
    sign_in(remote, &reconnect_args(remote), false)?;
    Ok(json!({}))
}

/// `driveConnectCancel`: stops the remote's sign in, if one runs, and
/// answers once it ended and its last event went out (or after
/// `CANCEL_WAIT`), so a new sign in for it can start at once.
pub fn cancel(remote: &str) -> Value {
    let mut running = lock(&SIGNING_IN);
    if let Some(sign_in) = running.get_mut(remote) {
        sign_in.cancelled = true;
        // SAFETY: plain syscall on the pid of our own rclone child.
        unsafe { libc::kill(sign_in.pid as libc::pid_t, libc::SIGTERM) };
    }
    let deadline = Instant::now() + CANCEL_WAIT;
    while running.contains_key(remote) {
        let left = deadline.saturating_duration_since(Instant::now());
        if left.is_zero() {
            break;
        }
        running = ENDED.wait_timeout(running, left).unwrap_or_else(|e| e.into_inner()).0;
    }
    json!({})
}

/// Removes a new remote that never signed in, and its label.
fn forget_remote(remote: &str) {
    let _ = rclone::output(&["config", "delete", remote]);
    let _ = config::update(|config| Ok(config.accounts.remove(remote)));
    super::accounts::forget();
}

fn event(remote: &str, state: &str, error: &str) {
    crate::proto::event("driveConnect", json!({ "remote": remote, "state": state, "error": error }));
}

/// Starts rclone's sign in for `remote`; a thread waits for it to end.
fn sign_in(remote: &str, args: &[String], fresh: bool) -> Result<()> {
    let mut running = lock(&SIGNING_IN);
    if running.contains_key(remote) {
        bail!("already signing in to {remote}");
    }
    let child = rclone::command(args).stdout(Stdio::null()).stderr(Stdio::piped()).spawn()?;
    running.insert(remote.to_owned(), SignIn { pid: child.id(), fresh, cancelled: false });
    drop(running);
    event(remote, "waiting", "");
    let remote = remote.to_owned();
    std::thread::spawn(move || finish(&remote, child));
    Ok(())
}

/// Waits for a sign in and reports how it ended; the entry leaves
/// `SIGNING_IN` only after the last event, so a cancel answers after it.
fn finish(remote: &str, mut child: Child) {
    let lines: Vec<LogLine> = child.stderr.take().map_or_else(Vec::new, |stderr| {
        BufReader::new(stderr).lines().map_while(Result::ok).map(|line| LogLine::parse(&line)).collect()
    });
    let status = child.wait();
    let (fresh, cancelled) = lock(&SIGNING_IN).get(remote).map_or((false, false), |s| (s.fresh, s.cancelled));
    if cancelled {
        if fresh {
            forget_remote(remote);
        }
        event(remote, "cancelled", "");
    } else if status.as_ref().is_ok_and(|s| s.success()) {
        super::accounts::forget();
        super::super::backup::resume_signed_out(remote);
        event(remote, "done", "");
        super::about::refresh(remote);
        crate::fs::watch::places_changed();
    } else {
        let errors: Vec<String> = lines.iter().filter(|l| l.is_error()).map(|l| l.msg.clone()).collect();
        let message = errors.last().cloned().unwrap_or_else(|| "sign in failed".into());
        event(remote, "failed", &classify(&errors, &message).to_string());
    }
    lock(&SIGNING_IN).remove(remote);
    ENDED.notify_all();
}
