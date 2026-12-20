//! One parsed nix line applied to the run.

use std::collections::HashMap;
use std::time::Instant;

use crate::switch::nix::{BUILDS, COPY_PATHS, Line};
use crate::switch::run::{Kind, Run};

/// Open builds and copy activities followed per connection; nix has a
/// handful, so more is a writer that is not nix.
const MAX_ACTIVITIES: usize = 256;

/// One parsed line of connection `conn`, whose activities' types are in
/// `activities`.
pub fn apply(run: &mut Run, conn: u64, activities: &mut HashMap<u64, u64>, line: Line, now: Instant) {
    match line {
        Line::Start => return run.start(true, now),
        Line::End(status) => return run.end(status, now),
        _ => run.nix(conn, now),
    }
    match line {
        Line::Activity { id, kind } => {
            if (kind == BUILDS || kind == COPY_PATHS) && activities.len() < MAX_ACTIVITIES {
                activities.insert(id, kind);
            }
        }
        Line::Progress { id, done, expected } => {
            let kind = match activities.get(&id) {
                Some(&BUILDS) => Kind::Builds,
                Some(&COPY_PATHS) => Kind::Downloads,
                _ => return,
            };
            run.progress(conn, id, kind, done, expected);
        }
        Line::Stop { id } => {
            activities.remove(&id);
            run.stopped(conn, id);
        }
        Line::Error(text) => run.error(text),
        Line::Start | Line::End(_) | Line::Other => {}
    }
}
