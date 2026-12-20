//! The view's shared state: the engine under one lock, the island's clock offset,
//! the boundary timer and the sends that keep derived events behind their cause.

use std::collections::HashMap;
use std::sync::{LazyLock, Mutex, MutexGuard};
use std::time::{SystemTime, UNIX_EPOCH};

use serde_json::Value;

use super::engine::{Emits, Engine};
use super::{keep, time};
use crate::proto::{self, Req};

pub(super) struct Shared {
    pub(super) engine: Engine,
    /// The island's dev clock offset (Clock.offset), in ms.
    pub(super) offset: i64,
    /// `remove` requests in flight: what the island drops when it succeeds.
    pub(super) removes: HashMap<String, Vec<(String, String)>>,
}

impl Shared {
    pub(super) fn now(&self) -> i64 {
        let ms = SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_millis() as i64);
        ms + self.offset
    }

    /// An op's `at` is the island's clock: the helper's never runs behind
    /// it (the two read the time a millisecond apart, rounded apart), or a
    /// call left "now" would already look over.
    pub(super) fn keep_up(&mut self, req: &Req) {
        let at = req.get("at").and_then(Value::as_f64).map(|at| at as i64);
        if let Some(lag) = at.map(|at| at - self.now()).filter(|&lag| lag > 0) {
            self.offset += lag;
        }
    }
}

static SHARED: LazyLock<Mutex<Shared>> = LazyLock::new(|| {
    let mut shared =
        Shared { engine: Engine::new(time::zone::Zone::local()), offset: 0, removes: HashMap::new() };
    if let Some(path) = keep::path() {
        let now = shared.now();
        shared.engine.keep_in(path, now);
    }
    Mutex::new(shared)
});

pub(super) static WAKER: LazyLock<Option<time::wake::Waker>> = LazyLock::new(|| {
    time::wake::Waker::new()
        .inspect_err(|error| eprintln!("isla-calendar: no wall timer, polling each second: {error}"))
        .ok()
});

pub(super) fn lock() -> MutexGuard<'static, Shared> {
    SHARED.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

pub(super) fn ring() {
    if let Some(waker) = WAKER.as_ref() {
        waker.ring();
    }
}

/// Sends while the lock is held, so derived events follow their cause;
/// the boundary thread looks again (the deadline may have moved).
pub(super) fn emit(emits: Emits) {
    send(emits);
    ring();
}

pub(super) fn send(emits: Emits) {
    for (name, fields) in emits {
        proto::event(name, fields);
    }
}
