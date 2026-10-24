//! The NixOS switch listener: the `switch` script and nix's json log
//! write to a Unix socket, readers update one run, and one emitter thread
//! sends `switch` events at most every 250 ms. PROTOCOL.md, "NixOS switch".

#[cfg(test)]
mod limits;
mod listen;
mod nix;
#[cfg(test)]
mod real_logs;
mod run;
#[cfg(test)]
mod tests;

use std::path::PathBuf;
use std::sync::{Arc, Condvar, Mutex, MutexGuard};
use std::time::{Duration, Instant};

use crate::proto;
use run::{Run, Snapshot};

/// The emitter's minimum spacing between two events.
const SPACING: Duration = Duration::from_millis(250);

/// The run, and the condition the emitter waits on.
pub struct Shared {
    run: Mutex<Run>,
    changed: Condvar,
}

impl Shared {
    fn lock(&self) -> MutexGuard<'_, Run> {
        self.run.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
    }

    /// Applies a change and wakes the emitter only when the event moved.
    fn update(&self, change: impl FnOnce(&mut Run)) {
        let mut run = self.lock();
        let before = run.snapshot();
        change(&mut run);
        if run.snapshot() != before {
            self.changed.notify_one();
        }
    }

    /// Blocks until the event differs from `last`. The 30 min stale
    /// guard is armed only while a run is running.
    fn wait_change(&self, last: &Snapshot) {
        let mut run = self.lock();
        while run.snapshot() == *last {
            run = match run.stale_in(Instant::now()) {
                Some(timeout) => self.changed.wait_timeout(run, timeout).unwrap_or_else(|p| p.into_inner()).0,
                None => self.changed.wait(run).unwrap_or_else(|p| p.into_inner()),
            };
            run.expire(Instant::now());
        }
    }
}

/// The bound socket, removed when the island goes away.
pub struct Switch {
    path: PathBuf,
}

impl Switch {
    pub fn close(&self) {
        let _ = std::fs::remove_file(&self.path);
    }
}

/// `ISLA_SWITCH_SOCKET`, else `$XDG_RUNTIME_DIR/isla/switch.sock`.
fn socket_path() -> Option<PathBuf> {
    let var = |name| std::env::var_os(name).filter(|value| !value.is_empty());
    var("ISLA_SWITCH_SOCKET")
        .map(PathBuf::from)
        .or_else(|| var("XDG_RUNTIME_DIR").map(|dir| PathBuf::from(dir).join("isla/switch.sock")))
}

/// Binds the socket and starts the accept and emitter threads; None (and
/// a log line) when there is no path or it cannot be bound.
pub fn start() -> Option<Switch> {
    let Some(path) = socket_path() else {
        eprintln!("isla-system: no ISLA_SWITCH_SOCKET nor XDG_RUNTIME_DIR: no switch listener");
        return None;
    };
    let listener = match listen::bind(&path) {
        Ok(listener) => listener,
        Err(error) => {
            eprintln!("isla-system: switch socket {}: {error}", path.display());
            return None;
        }
    };
    let shared = Arc::new(Shared { run: Mutex::new(Run::new(Instant::now())), changed: Condvar::new() });
    let emitter = shared.clone();
    std::thread::spawn(move || emit(&emitter));
    std::thread::spawn(move || listen::accept(&listener, &shared));
    Some(Switch { path })
}

/// Sends the latest event when it changed, at most one per 250 ms.
/// Nothing at start: the island assumes `idle`.
fn emit(shared: &Shared) {
    let mut last = shared.lock().snapshot();
    let mut sent_at: Option<Instant> = None;
    loop {
        shared.wait_change(&last);
        if let Some(next) = sent_at.map(|at| at + SPACING) {
            std::thread::sleep(next.saturating_duration_since(Instant::now()));
        }
        let now = shared.lock().snapshot();
        if now == last {
            continue;
        }
        proto::event("switch", now.to_json());
        sent_at = Some(Instant::now());
        last = now;
    }
}
