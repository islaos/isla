//! The state of the current NixOS switch: what the markers and nix's
//! connections said, reduced to the `switch` event's fields.

mod progress;
mod state;

use std::collections::HashSet;
use std::time::{Duration, Instant};

use progress::Progress;
pub use state::{Kind, Phase, Snapshot, State};

/// A marked run silent this long, with no connection open, was killed.
pub const STALE: Duration = Duration::from_secs(30 * 60);
/// nixos-rebuild's exit status when the new generation is active but
/// some units failed to start.
pub const SWITCHED_WITH_FAILED_UNITS: i64 = 4;

pub struct Run {
    state: State,
    phase: Phase,
    builds: Progress,
    downloads: Progress,
    error: String,
    status: i64,
    /// Started by the script's marker, so it ends with the end marker.
    marked: bool,
    /// The run's open nix connections.
    conns: HashSet<u64>,
    /// Whether a nix connection joined the run.
    seen: bool,
    /// The last marker or connection closing.
    touched: Instant,
}

impl Run {
    pub fn new(now: Instant) -> Run {
        Run {
            state: State::Idle,
            phase: Phase::Evaluating,
            builds: Progress::default(),
            downloads: Progress::default(),
            error: String::new(),
            status: 0,
            marked: false,
            conns: HashSet::new(),
            seen: false,
            touched: now,
        }
    }

    pub fn snapshot(&self) -> Snapshot {
        let counts = if self.phase == Phase::Downloading { self.downloads } else { self.builds };
        Snapshot {
            state: self.state,
            phase: self.phase,
            done: counts.done,
            expected: counts.expected,
            error: self.error.clone(),
            status: self.status,
        }
    }

    /// A new run: by the start marker (`marked`) or a nix connection.
    pub fn start(&mut self, marked: bool, now: Instant) {
        *self = Run::new(now);
        self.state = State::Running;
        self.marked = marked;
    }

    /// The end marker: `done` on status 0, and on 4 (nixos-rebuild:
    /// switched, but some units failed), else `failed`. The status goes in
    /// the event as is; the island picks the words.
    pub fn end(&mut self, status: i64, now: Instant) {
        if self.state != State::Running {
            self.start(true, now);
        }
        self.status = status;
        self.state =
            if status == 0 || status == SWITCHED_WITH_FAILED_UNITS { State::Done } else { State::Failed };
        self.conns.clear();
        self.touched = now;
    }

    /// A line from nix connection `conn`: it joins the run, or starts one.
    pub fn nix(&mut self, conn: u64, now: Instant) {
        if self.state != State::Running {
            self.start(false, now);
        }
        self.conns.insert(conn);
        self.seen = true;
    }

    /// The first error of a run: in a dependency chain the leaf fails
    /// first, and every parent after it only says "1 dependency failed".
    pub fn error(&mut self, text: String) {
        if self.state == State::Running && self.error.is_empty() && !text.is_empty() {
            self.error = text;
        }
    }

    /// Connection `conn` closed; an unmarked run ends with its last one.
    pub fn closed(&mut self, conn: u64, now: Instant) {
        if !self.conns.remove(&conn) {
            return;
        }
        for progress in [&mut self.builds, &mut self.downloads] {
            if progress.open.is_some_and(|(open, _)| open == conn) {
                progress.open = None;
            }
        }
        self.touched = now;
        self.recompute();
        if self.conns.is_empty() && !self.marked {
            let failed = !self.error.is_empty();
            self.state = if failed { State::Failed } else { State::Done };
            self.status = i64::from(failed);
        }
    }

    /// How long the emitter may wait before `expire`; None unless running
    /// (the wait is then unbounded). While nix is connected, a full 30 min.
    pub fn stale_in(&self, now: Instant) -> Option<Duration> {
        if self.state != State::Running {
            return None;
        }
        if !self.conns.is_empty() {
            return Some(STALE);
        }
        Some((self.touched + STALE).saturating_duration_since(now).max(Duration::from_secs(1)))
    }

    /// A marked run silent for 30 min with nothing connected goes idle.
    pub fn expire(&mut self, now: Instant) {
        let silent = now.saturating_duration_since(self.touched) >= STALE;
        if self.state == State::Running && self.marked && self.conns.is_empty() && silent {
            self.state = State::Idle;
        }
    }
}
