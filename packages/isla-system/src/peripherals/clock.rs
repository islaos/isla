//! When the thread looks at the devices by itself: batteries every few
//! minutes, and who is connected to a receiver more often.

use std::time::{Duration, Instant};

use super::hub::Hub;

const TICK: Duration = Duration::from_secs(300);
/// Receivers that do not say when their keyboard comes and goes.
const LOOK: Duration = Duration::from_secs(30);
/// A keyboard that left its cable takes a moment to join its receiver.
const REJOIN: Duration = Duration::from_secs(3);

pub struct Clock {
    tick: Instant,
    look: Instant,
}

impl Clock {
    pub fn new() -> Clock {
        Clock { tick: Instant::now() + TICK, look: Instant::now() + LOOK }
    }

    /// How long the thread may sleep.
    pub fn left(&self, hub: &Hub) -> Duration {
        let next = if hub.looks() { self.tick.min(self.look) } else { self.tick };
        next.saturating_duration_since(Instant::now())
    }

    /// A node came or went: looks now, and again once things settle.
    pub fn moved(&mut self, hub: &mut Hub) {
        hub.look();
        self.look = Instant::now() + REJOIN;
    }

    pub fn run(&mut self, hub: &mut Hub) {
        if Instant::now() >= self.look {
            hub.look();
            self.look = Instant::now() + LOOK;
        }
        if Instant::now() >= self.tick {
            hub.tick();
            self.tick = Instant::now() + TICK;
        }
    }
}
