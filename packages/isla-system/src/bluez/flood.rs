//! The flood limits on requests the island did not start: per device, across
//! every device, and on how many devices are remembered. Requests for a
//! pairing the island started are the user's own and never count.

use std::collections::{HashMap, HashSet};
use std::time::{Duration, Instant};

/// A device the island is not pairing may ask this often per window...
pub const DEVICE_COUNT: usize = 3;
/// ...and every such device together this often.
pub const GLOBAL_COUNT: usize = 10;
pub const WINDOW: Duration = Duration::from_secs(60);
/// At most this many devices are remembered; past it, new ones are refused.
pub const DEVICES_MAX: usize = 32;

#[derive(Default)]
pub struct Flood {
    /// When each device asked on its own, within the window.
    history: HashMap<String, Vec<Instant>>,
    /// When any device asked on its own, within the window.
    global: Vec<Instant>,
    /// Devices the island is pairing (its `pair` request).
    pairing: HashSet<String>,
}

impl Flood {
    /// Counts a request from `device` and says whether it may reach the
    /// island. Forgets every timestamp older than the window first, and
    /// the devices left with none.
    pub fn allow(&mut self, device: &str, now: Instant) -> bool {
        if self.pairing.contains(device) {
            return true;
        }
        let fresh = |t: &Instant| now.duration_since(*t) < WINDOW;
        self.global.retain(fresh);
        self.history.retain(|_, times| {
            times.retain(fresh);
            !times.is_empty()
        });
        let known = self.history.get(device).map_or(0, Vec::len);
        if known >= DEVICE_COUNT || self.global.len() >= GLOBAL_COUNT {
            return false;
        }
        if known == 0 && self.history.len() >= DEVICES_MAX {
            return false;
        }
        self.global.push(now);
        self.history.entry(device.to_owned()).or_default().push(now);
        true
    }

    /// The island starts pairing `device`: its requests are the user's, and
    /// its history is forgiven.
    pub fn begin_pair(&mut self, device: &str) {
        self.pairing.insert(device.to_owned());
        self.history.remove(device);
    }

    pub fn pairing(&self, device: &str) -> bool {
        self.pairing.contains(device)
    }

    pub fn end_pair(&mut self, device: &str) {
        self.pairing.remove(device);
    }

    #[cfg(test)]
    pub fn remembered(&self) -> usize {
        self.history.len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn device(i: usize) -> String {
        format!("/org/bluez/hci0/dev_{i:02}")
    }

    #[test]
    fn one_device_asks_three_times_a_minute() {
        let mut f = Flood::default();
        let start = Instant::now();
        for i in 0..DEVICE_COUNT as u64 {
            assert!(f.allow(&device(0), start + Duration::from_secs(i)));
        }
        assert!(!f.allow(&device(0), start + Duration::from_secs(10)));
        assert!(f.allow(&device(0), start + WINDOW + Duration::from_secs(5)));
    }

    #[test]
    fn every_device_together_asks_ten_times_a_minute() {
        let mut f = Flood::default();
        let now = Instant::now();
        for i in 0..GLOBAL_COUNT {
            assert!(f.allow(&device(i), now));
        }
        assert!(!f.allow(&device(GLOBAL_COUNT), now), "a new device is refused too");
        assert!(f.allow(&device(GLOBAL_COUNT), now + WINDOW));
    }

    #[test]
    fn devices_with_nothing_left_in_the_window_are_forgotten() {
        let mut f = Flood::default();
        let start = Instant::now();
        for i in 0..GLOBAL_COUNT {
            f.allow(&device(i), start);
        }
        assert_eq!(f.remembered(), GLOBAL_COUNT);
        f.allow(&device(99), start + WINDOW);
        assert_eq!(f.remembered(), 1);
    }

    #[test]
    fn the_island_s_own_pairings_never_count() {
        let mut f = Flood::default();
        let now = Instant::now();
        for _ in 0..DEVICE_COUNT {
            f.allow(&device(0), now);
        }
        f.begin_pair(&device(0));
        for _ in 0..GLOBAL_COUNT + 2 {
            assert!(f.allow(&device(0), now));
        }
        f.end_pair(&device(0));
        assert!(f.allow(&device(0), now), "its history was forgiven");
    }
}
