//! The connection slots: at most 8 readers, the oldest silent one evicted.

use std::collections::{BTreeMap, HashSet};
use std::net::Shutdown;
use std::os::unix::net::UnixStream;
use std::sync::{Arc, Mutex, PoisonError};

const MAX_CONNS: usize = 8;

/// The connections being read, by id, and the ones that have not joined
/// (sent a nix line or a marker) yet, oldest first, with a handle to shut
/// them down.
#[derive(Default)]
pub struct Slots {
    readers: HashSet<u64>,
    waiting: BTreeMap<u64, UnixStream>,
}

impl Slots {
    /// Takes a slot for `id`: a free one, else the oldest waiting
    /// connection's (shut down, so its reader ends); false when every slot
    /// belongs to a writer that joined.
    pub fn admit(&mut self, id: u64, stream: &UnixStream) -> bool {
        if self.readers.len() >= MAX_CONNS {
            let Some((oldest, handle)) = self.waiting.pop_first() else { return false };
            let _ = handle.shutdown(Shutdown::Both);
            self.readers.remove(&oldest);
        }
        self.readers.insert(id);
        if let Ok(handle) = stream.try_clone() {
            self.waiting.insert(id, handle);
        }
        true
    }

    pub fn joined(&mut self, id: u64) {
        self.waiting.remove(&id);
    }

    /// The reader of `id` ended (an evicted one already gave its slot).
    pub fn left(&mut self, id: u64) {
        self.waiting.remove(&id);
        self.readers.remove(&id);
    }
}

pub(super) type SharedSlots = Arc<Mutex<Slots>>;

pub(super) fn lock(slots: &SharedSlots) -> std::sync::MutexGuard<'_, Slots> {
    slots.lock().unwrap_or_else(PoisonError::into_inner)
}
