//! Progress counts of builds and downloads, and the phase they decide.

use super::{Kind, Phase, Run};

/// A progress: its last counts, and the activity reporting it while open
/// (connection id, activity id). Only an open one holds its phase.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct Progress {
    pub(super) done: u64,
    pub(super) expected: u64,
    pub(super) open: Option<(u64, u64)>,
}

impl Progress {
    pub(super) fn holds(&self) -> bool {
        self.open.is_some() && self.expected > 0 && self.done < self.expected
    }
}

impl Run {
    pub fn progress(&mut self, conn: u64, id: u64, kind: Kind, done: u64, expected: u64) {
        if !self.conns.contains(&conn) {
            return;
        }
        let progress = match kind {
            Kind::Builds => &mut self.builds,
            Kind::Downloads => &mut self.downloads,
        };
        *progress = Progress { done, expected, open: Some((conn, id)) };
        self.recompute();
    }

    /// Activity `id` of `conn` stopped.
    pub fn stopped(&mut self, conn: u64, id: u64) {
        for progress in [&mut self.builds, &mut self.downloads] {
            if progress.open == Some((conn, id)) {
                progress.open = None;
            }
        }
        self.recompute();
    }

    pub(super) fn recompute(&mut self) {
        if self.builds.holds() {
            self.phase = Phase::Building;
        } else if self.downloads.holds() {
            self.phase = Phase::Downloading;
        } else if self.seen && self.conns.is_empty() {
            self.phase = Phase::Activating;
        }
    }
}
