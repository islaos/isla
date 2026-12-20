//! The requests waiting for the island: one entry per agent call, deduped
//! per device and capped, behind the flood limits (flood.rs), and how an
//! answer of the island's becomes one for BlueZ. Pure bookkeeping (no
//! D-Bus, no clock of its own), so it is unit tested (table/tests.rs).

mod kinds;

use std::time::{Duration, Instant};

use super::flood::Flood;
pub use kinds::{Answer, Kind, Refusal, decide};

/// At most this many requests wait at once.
pub const MAX_PENDING: usize = 3;

struct Pending {
    id: u64,
    kind: Kind,
    device: String,
    sender: async_channel::Sender<Answer>,
}

/// A Cancel this soon after a waiting request ended is about that request
/// (BlueZ's Cancel and the failed Pair's reply may come in either order).
pub const CANCEL_GRACE: Duration = Duration::from_secs(2);

#[derive(Default)]
pub struct Table {
    next: u64,
    pending: Vec<Pending>,
    flood: Flood,
    /// When a request BlueZ waited on last ended without the island's answer.
    wait_ended: Option<Instant>,
}

/// A request let through: its id and where its answer arrives.
pub type Opened = (u64, async_channel::Receiver<Answer>);

impl Table {
    /// Opens a request, or says why it may not reach the island. A display
    /// kind repeated for the same device (BlueZ updates the digits typed)
    /// is `Ok(None)`: already on the island.
    pub fn open(&mut self, kind: Kind, device: &str, now: Instant) -> Result<Option<Opened>, Refusal> {
        if let Some(p) = self.pending.iter().find(|p| p.device == device) {
            return if p.kind == kind && !kind.waits() { Ok(None) } else { Err(Refusal::Busy) };
        }
        if self.pending.len() >= MAX_PENDING {
            return Err(Refusal::Full);
        }
        if !self.flood.allow(device, now) {
            return Err(Refusal::Flood);
        }
        self.next += 1;
        let (sender, receiver) = async_channel::bounded(1);
        self.pending.push(Pending { id: self.next, kind, device: device.to_owned(), sender });
        Ok(Some((self.next, receiver)))
    }

    /// The kind of request `id`, while it waits.
    pub fn kind(&self, id: u64) -> Option<Kind> {
        self.pending.iter().find(|p| p.id == id).map(|p| p.kind)
    }

    /// The island started this device's pairing (its own `pair`).
    pub fn island_pairing(&self, device: &str) -> bool {
        self.flood.pairing(device)
    }

    /// Hands `answer` to request `id`; false when no such request waits.
    pub fn answer(&mut self, id: u64, answer: Answer) -> bool {
        match self.pending.iter().position(|p| p.id == id) {
            Some(i) => {
                let p = self.pending.remove(i);
                let _ = p.sender.try_send(answer);
                true
            }
            None => false,
        }
    }

    /// Drops request `id` once its call is over (timed out, answered).
    pub fn finish(&mut self, id: u64) {
        self.pending.retain(|p| p.id != id);
    }

    /// Ends every request with `answer` (the island gone).
    pub fn end_all(&mut self, answer: &Answer) {
        for p in self.pending.drain(..) {
            let _ = p.sender.try_send(answer.clone());
        }
    }

    /// BlueZ's Cancel, which names no request: it ends the requests BlueZ
    /// is waiting on, or when none waits (and none just ended, which the
    /// Cancel is then about), the displays (each display's own task then
    /// cancels its pairing).
    pub fn cancel(&mut self, now: Instant) {
        let waiting = self.pending.iter().any(|p| p.kind.waits());
        let just_ended = self.wait_ended.is_some_and(|t| now.duration_since(t) < CANCEL_GRACE);
        if !waiting && just_ended {
            return;
        }
        self.pending.retain(|p| {
            if p.kind.waits() != waiting {
                return true;
            }
            let _ = p.sender.try_send(Answer::Cancelled);
            false
        });
    }

    /// Ends the requests of one device (its pairing finished).
    pub fn end_device(&mut self, device: &str, answer: &Answer, now: Instant) {
        let mut waited = false;
        self.pending.retain(|p| {
            if p.device != device {
                return true;
            }
            waited |= p.kind.waits();
            let _ = p.sender.try_send(answer.clone());
            false
        });
        if waited {
            self.wait_ended = Some(now);
        }
    }

    pub fn begin_pair(&mut self, device: &str) {
        self.flood.begin_pair(device);
    }

    pub fn end_pair(&mut self, device: &str) {
        self.flood.end_pair(device);
    }
}

#[cfg(test)]
mod tests;
