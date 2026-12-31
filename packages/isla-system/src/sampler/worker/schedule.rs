//! The running watch's deadlines: the next sample and the processes'.

use std::time::Instant;

use super::super::{FIRST, Kinds, PROCESSES_EVERY, PROCESSES_FIRST, Watch};

pub(super) struct Running {
    pub(super) watch: Watch,
    pub(super) next: Instant,
    processes_at: Instant,
}

impl Running {
    pub(super) fn start(watch: Watch, now: Instant) -> Running {
        Running { watch, next: now + FIRST, processes_at: processes_start(now) }
    }

    /// A first process kind starts the processes' schedule over; one added
    /// beside the other joins it.
    pub(super) fn restart_processes(&mut self, added: Kinds, old: Kinds, now: Instant) {
        if added.has(Kinds::ANY_PROCESSES) && !old.has(Kinds::ANY_PROCESSES) {
            self.processes_at = processes_start(now);
        }
    }

    /// The kinds of the sample due now: the process kinds at most every 2 s.
    pub(super) fn due(&mut self, now: Instant) -> Kinds {
        let kinds = self.watch.kinds;
        if !kinds.has(Kinds::ANY_PROCESSES) {
            return kinds;
        }
        if now.saturating_duration_since(self.processes_at) >= PROCESSES_EVERY {
            self.processes_at = now;
            kinds
        } else {
            kinds.without(Kinds::ANY_PROCESSES)
        }
    }
}

/// The processes' first refresh comes 1 s after their baseline, then every
/// 2 s: the card fills its list sooner than a full period.
fn processes_start(now: Instant) -> Instant {
    now.checked_sub(PROCESSES_EVERY - PROCESSES_FIRST).unwrap_or(now)
}
