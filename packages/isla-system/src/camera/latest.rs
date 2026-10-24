//! The holder list last announced, shared by the watch thread and the
//! request handler. Both write to stdout while holding its lock, so a
//! `camera` reply can never go out after a newer `camera` event: the island
//! sees the lists in the order they were true.

use std::sync::{Mutex, MutexGuard};

use serde_json::Value;

#[derive(Default)]
pub struct Latest {
    /// The list, None until the first look.
    list: Mutex<Option<Vec<Value>>>,
}

impl Latest {
    /// Stores `now` and calls `emit` with it, under the lock, when it is
    /// the first list or differs from the last one.
    pub fn publish(&self, now: Vec<Value>, emit: impl FnOnce(&[Value])) {
        let mut list = self.lock();
        if list.as_ref() != Some(&now) {
            emit(&now);
            *list = Some(now);
        }
    }

    /// Calls `reply` with the last list (empty before the first look),
    /// under the lock.
    pub fn answer(&self, reply: impl FnOnce(&[Value])) {
        reply(self.lock().as_deref().unwrap_or(&[]));
    }

    /// A panic while writing a list leaves the last list whole, so a
    /// poisoned lock still holds a valid one.
    fn lock(&self) -> MutexGuard<'_, Option<Vec<Value>>> {
        self.list.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
    }
}

#[cfg(test)]
mod tests {
    use std::sync::{Arc, Mutex, MutexGuard};
    use std::thread;
    use std::time::Duration;

    use serde_json::json;

    use super::Latest;

    fn lock<T>(mutex: &Mutex<T>) -> MutexGuard<'_, T> {
        mutex.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
    }

    #[test]
    fn a_list_equal_to_the_last_is_not_repeated() {
        let latest = Latest::default();
        let mut sent = Vec::new();
        latest.publish(vec![], |l| sent.push(l.to_vec()));
        latest.publish(vec![], |l| sent.push(l.to_vec()));
        latest.publish(vec![json!(1)], |l| sent.push(l.to_vec()));
        assert_eq!(sent, vec![vec![], vec![json!(1)]], "the first list goes out even when empty");
    }

    #[test]
    fn a_reply_in_progress_holds_back_a_newer_event() {
        let latest = Arc::new(Latest::default());
        latest.publish(vec![json!("old")], |_| {});
        let out = Arc::new(Mutex::new(Vec::new()));
        let mut event = None;
        latest.answer(|list| {
            // A change lands while the reply is being written.
            let (latest, out2) = (Arc::clone(&latest), Arc::clone(&out));
            let publish = thread::spawn(move || {
                latest.publish(vec![json!("new")], |l| lock(&out2).push(("event", l.to_vec())));
            });
            thread::sleep(Duration::from_millis(50));
            lock(&out).push(("reply", list.to_vec()));
            // The event cannot go out before the reply has.
            assert!(!publish.is_finished());
            event = Some(publish);
        });
        event.expect("the reply ran").join().expect("the event thread ends");
        let order = lock(&out).clone();
        assert_eq!(order, vec![("reply", vec![json!("old")]), ("event", vec![json!("new")])]);
    }
}
