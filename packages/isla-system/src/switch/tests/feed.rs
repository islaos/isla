//! A run fed line by line, as one connection's reader feeds it.

use std::collections::HashMap;
use std::time::Instant;

use crate::switch::listen::apply;
use crate::switch::nix::parse;
use crate::switch::run::{Phase, Run, Snapshot, State};

/// A run fed line by line, as one connection's reader feeds it.
pub(super) struct Feed {
    pub(super) run: Run,
    activities: HashMap<u64, HashMap<u64, u64>>,
    pub(super) now: Instant,
}

impl Feed {
    pub(super) fn new() -> Feed {
        let now = Instant::now();
        Feed { run: Run::new(now), activities: HashMap::new(), now }
    }

    pub(super) fn line(&mut self, conn: u64, text: &str) -> Snapshot {
        let line = parse(text.as_bytes()).expect(text);
        apply(&mut self.run, conn, self.activities.entry(conn).or_default(), line, self.now);
        self.run.snapshot()
    }

    pub(super) fn close(&mut self, conn: u64) -> Snapshot {
        self.run.closed(conn, self.now);
        self.run.snapshot()
    }
}

pub(super) fn counts(snapshot: &Snapshot) -> (State, Phase, u64, u64) {
    (snapshot.state, snapshot.phase, snapshot.done, snapshot.expected)
}
