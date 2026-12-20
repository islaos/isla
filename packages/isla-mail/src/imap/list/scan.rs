//! The newest-first scan of a box's UIDs for the threads a page needs.

use anyhow::Result;

use crate::imap::Session;
use crate::imap::cmd::fetch;
use crate::threads::candidates;

/// UIDs whose thread ids one FETCH asks for while scanning.
const SCAN: usize = 300;

/// The box's matching UIDs, newest first, and the thread of each one
/// scanned so far.
pub(super) struct Scan {
    pub uids: Vec<u32>,
    pub done: usize,
    pub pairs: Vec<(u32, String)>,
}

impl Scan {
    /// Scans on until `want` threads are known or every UID is scanned.
    pub fn more(&mut self, s: &mut Session, cursor: &str, want: usize) -> Result<()> {
        while self.done < self.uids.len() && candidates(&self.pairs, cursor, want).len() < want {
            let end = (self.done + SCAN).min(self.uids.len());
            let mut got: Vec<(u32, String)> = fetch(s, &self.uids[self.done..end], "(UID X-GM-THRID)")?
                .into_iter()
                .map(|f| (f.uid, f.thread.to_string()))
                .collect();
            got.sort_by_key(|p| std::cmp::Reverse(p.0));
            self.pairs.extend(got);
            self.done = end;
        }
        Ok(())
    }
}
