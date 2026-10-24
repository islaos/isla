//! The requests waiting for the island: one entry per agent call, deduped
//! per device and capped, behind the flood limits (flood.rs), and how an
//! answer of the island's becomes one for BlueZ. Pure bookkeeping (no
//! D-Bus, no clock of its own), so it is unit tested (table/tests.rs).

use std::time::{Duration, Instant};

use super::flood::Flood;
use super::words::{passkey, valid_pin};

/// What BlueZ asks the agent.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    /// RequestConfirmation: both sides show the same passkey.
    Confirm,
    /// RequestAuthorization: an incoming pairing without a code.
    Authorize,
    /// AuthorizeService: a device that is not trusted wants a profile.
    Service,
    /// RequestPinCode: the user types the device's PIN.
    PinCode,
    /// RequestPasskey: the user types the device's 6 digit passkey.
    Passkey,
    /// DisplayPasskey: the user types this passkey on the device.
    DisplayPasskey,
    /// DisplayPinCode: the user types this PIN on the device.
    DisplayPinCode,
}

impl Kind {
    pub fn name(self) -> &'static str {
        match self {
            Kind::Confirm => "confirm",
            Kind::Authorize => "authorize",
            Kind::Service => "service",
            Kind::PinCode => "pinCode",
            Kind::Passkey => "passkey",
            Kind::DisplayPasskey => "displayPasskey",
            Kind::DisplayPinCode => "displayPinCode",
        }
    }

    /// BlueZ waits for the answer (the display kinds are answered at once
    /// and only shown until the pairing ends).
    pub fn waits(self) -> bool {
        !matches!(self, Kind::DisplayPasskey | Kind::DisplayPinCode)
    }
}

/// How a request ended.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Answer {
    /// The user accepted; the PIN or passkey they typed for the entry kinds.
    Accept(Option<String>),
    Decline,
    /// BlueZ called Cancel.
    Cancelled,
    /// Nobody answered in time.
    Timeout,
    /// The island went away (stdin closed).
    Closed,
    /// The pairing it belonged to ended (display kinds).
    Ended,
}

impl Answer {
    /// The `withdrawn` reason the island hears, for every end it did not
    /// choose itself.
    pub fn reason(&self) -> Option<&'static str> {
        match self {
            Answer::Accept(_) | Answer::Decline => None,
            Answer::Cancelled => Some("cancelled"),
            Answer::Timeout => Some("timeout"),
            Answer::Closed => Some("closed"),
            Answer::Ended => Some("ended"),
        }
    }
}

/// Why a request never reached the island (BlueZ hears a rejection).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Refusal {
    /// The device already has a request on the island.
    Busy,
    /// The device, or every device together, asked too often.
    Flood,
    /// Too many requests are waiting.
    Full,
}

impl Refusal {
    pub fn name(self) -> &'static str {
        match self {
            Refusal::Busy => "busy",
            Refusal::Flood => "flood",
            Refusal::Full => "full",
        }
    }
}

/// The island's `answer {accept, pin}` for a request of `kind`: only an
/// explicit accept, with a PIN or passkey of the right shape for the entry
/// kinds, accepts. Err is the shape fault (the request keeps waiting).
pub fn decide(kind: Kind, accept: Option<bool>, pin: &str) -> Result<Answer, &'static str> {
    if accept != Some(true) {
        return Ok(Answer::Decline);
    }
    match kind {
        Kind::PinCode if valid_pin(pin) => Ok(Answer::Accept(Some(pin.to_owned()))),
        Kind::Passkey if passkey(pin).is_some() => Ok(Answer::Accept(Some(pin.to_owned()))),
        Kind::PinCode | Kind::Passkey => Err("the PIN or passkey has the wrong shape"),
        _ => Ok(Answer::Accept(None)),
    }
}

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
