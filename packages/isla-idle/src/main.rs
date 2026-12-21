//! isla-idle: Isla's idle daemon, what hypridle did for Isla. Reads idle.json
//! once (the settings path unit restarts the service when it changes), then
//! turns logind's, the compositor's and the inhibitors' events into locks and
//! monitor power through the state machine (machine/).

mod config;
mod login;
mod machine;
mod screensaver;
mod wayland;

use std::process::{Command, Stdio};
use std::sync::mpsc;

use config::Settings;
use login::Login;
use machine::{Action, Machine};

/// Runs the locker apart, so a slow lock never blocks the events.
fn run_locker(locker: &str) {
    match Command::new(locker).stdin(Stdio::null()).spawn() {
        Ok(mut child) => drop(std::thread::spawn(move || child.wait())),
        Err(error) => eprintln!("isla-idle: running {locker}: {error}"),
    }
}

fn fail(what: &str, error: impl std::fmt::Display) -> ! {
    eprintln!("isla-idle: {what}: {error}");
    std::process::exit(1)
}

fn main() {
    let Some(locker) = std::env::var("ISLA_LOCKER").ok().filter(|v| !v.is_empty()) else {
        fail("ISLA_LOCKER", "not set")
    };
    let cfg = Settings::load();
    let (tx, rx) = mpsc::channel();
    let mut login = Login::connect().unwrap_or_else(|e| fail("logind", e));
    login.watch(&tx);
    screensaver::start(tx.clone());
    let monitors = wayland::start(&cfg, tx).unwrap_or_else(|e| fail("Wayland", e));
    let mut machine = Machine::new(cfg);
    let mut actions = machine.start();
    loop {
        for action in actions {
            match action {
                Action::RunLocker => run_locker(&locker),
                Action::LockSession => login.lock_session(),
                Action::HoldSleep => login.hold_sleep(),
                Action::ReleaseSleep => login.release_sleep(),
                Action::MonitorsOff => monitors.set(false),
                Action::MonitorsOn => monitors.set(true),
            }
        }
        let Ok(event) = rx.recv() else { fail("events", "all sources ended") };
        actions = machine.handle(event);
    }
}
