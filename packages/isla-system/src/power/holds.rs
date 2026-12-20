//! The cookies of the holds this helper made and still has.

use std::collections::BTreeSet;
use std::sync::{Mutex, MutexGuard, PoisonError};

#[derive(Default)]
pub struct Holds(BTreeSet<u32>);

impl Holds {
    pub fn add(&mut self, cookie: u32) {
        self.0.insert(cookie);
    }

    /// Forgets a hold; false when it is not one of ours.
    pub fn take(&mut self, cookie: u32) -> bool {
        self.0.remove(&cookie)
    }
}

static HOLDS: Mutex<Holds> = Mutex::new(Holds(BTreeSet::new()));

pub fn holds() -> MutexGuard<'static, Holds> {
    HOLDS.lock().unwrap_or_else(PoisonError::into_inner)
}

#[cfg(test)]
mod tests {
    use super::Holds;

    #[test]
    fn forgets_only_its_own_holds_once() {
        let mut holds = Holds::default();
        holds.add(3);
        holds.add(5);
        assert!(!holds.take(4), "a hold another program made");
        assert!(holds.take(3));
        assert!(!holds.take(3), "released twice");
        assert!(holds.take(5));
    }
}
