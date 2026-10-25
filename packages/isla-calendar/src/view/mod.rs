//! The island's derived calendar (PROTOCOL.md, "View"): the shown events
//! merged and their overlaps, today's and tomorrow's, the next one, and
//! the live meeting's phases, computed here off the island's GUI thread
//! and pushed when they change.
//!
//! The helper keeps its own copy of what the island holds: every
//! `snapshot` line it sends and every write reply the island patches in go
//! through `relay`, which applies them in the order of the lines, under
//! one lock, and sends the derived events right after. One thread waits
//! for the next boundary (a phase, the day turning, an event ending) on a
//! wall clock timer (time/wake.rs), rung by requests and logind's resume.

mod act;
mod agenda;
mod engine;
mod item;
mod keep;
mod machine;
mod merge;
mod mirror;
mod time;

#[cfg(test)]
mod tests;

use std::collections::HashMap;
use std::sync::{LazyLock, Mutex, MutexGuard};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use serde_json::{Value, json};

use crate::proto::{self, Handled, Req};
use engine::{Emits, Engine};

struct Shared {
    engine: Engine,
    /// The island's dev clock offset (Clock.offset), in ms.
    offset: i64,
    /// `remove` requests in flight: what the island drops when it succeeds.
    removes: HashMap<String, Vec<(String, String)>>,
}

impl Shared {
    fn now(&self) -> i64 {
        let ms = SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_millis() as i64);
        ms + self.offset
    }

    /// An op's `at` is the island's clock: the helper's never runs behind
    /// it (the two read the time a millisecond apart, rounded apart), or a
    /// call left "now" would already look over.
    fn keep_up(&mut self, req: &Req) {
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

static WAKER: LazyLock<Option<time::wake::Waker>> = LazyLock::new(|| {
    time::wake::Waker::new()
        .inspect_err(|error| eprintln!("isla-calendar: no wall timer, polling each second: {error}"))
        .ok()
});

fn lock() -> MutexGuard<'static, Shared> {
    SHARED.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn ring() {
    if let Some(waker) = WAKER.as_ref() {
        waker.ring();
    }
}

/// Sends while the lock is held, so derived events follow their cause;
/// the boundary thread looks again (the deadline may have moved).
fn emit(emits: Emits) {
    send(emits);
    ring();
}

fn send(emits: Emits) {
    for (name, fields) in emits {
        proto::event(name, fields);
    }
}

/// Starts the boundary thread and the resume watch.
pub fn start() {
    time::resume::watch(ring);
    std::thread::spawn(|| {
        loop {
            let wall = {
                let mut s = lock();
                let now = s.now();
                let emits = s.engine.tick(now);
                send(emits);
                // At most a day ahead; the island's time less its offset.
                s.engine.deadline(now).min(now + 86_400_000) - s.offset
            };
            match WAKER.as_ref() {
                Some(waker) => _ = waker.wait_until(wall),
                None => std::thread::sleep(Duration::from_millis(1000)),
            }
        }
    });
}

/// `view`, `clock` and `live`; notes what a `remove` will drop.
pub fn handle(req: Req) -> Handled {
    if !matches!(req.cmd.as_str(), "view" | "clock" | "live" | "remove") {
        return Err(req);
    }
    let mut s = lock();
    s.keep_up(&req);
    let now = s.now();
    let emits = match req.cmd.as_str() {
        "view" => {
            s.engine.mirror.show(req.get("accounts").unwrap_or(&Value::Null), req.bool("complete", false));
            s.engine.rebuild(now)
        }
        "clock" => {
            s.offset = req.i64("offset").unwrap_or(0);
            let now = s.now();
            s.engine.tick(now)
        }
        "live" => match live(&mut s, &req, now) {
            Ok(true) => s.engine.tick(now),
            Ok(false) => Vec::new(),
            Err(error) => {
                drop(s);
                req.finish(Err(error));
                return Ok(());
            }
        },
        "remove" => {
            let reach =
                s.engine.reach(&req.str("event").unwrap_or_default(), &req.str("scope").unwrap_or_default());
            s.removes.insert(req.id.to_string(), reach);
            return Err(req);
        }
        _ => return Err(req),
    };
    emit(emits);
    drop(s);
    req.ok(json!({}));
    Ok(())
}

/// Applies one op; true when the island should look at once.
fn live(s: &mut Shared, req: &Req, now: i64) -> anyhow::Result<bool> {
    if req.str("op")? == "dnd" {
        s.engine.dnd = req.bool("on", false);
        return Ok(true);
    }
    s.engine.act(req, now)
}

/// Sends a `snapshot` line and takes it in.
pub fn relay_snapshot(line: &Value) {
    let mut s = lock();
    proto::send(line);
    s.engine.mirror.snapshot(line);
    let now = s.now();
    let emits = s.engine.rebuild(now);
    emit(emits);
}

/// Sends a reply line; a write's (what CalendarWrites patches in or
/// drops) is taken in too.
pub fn relay_reply(req: &Req, result: &Value, line: &Value) {
    let write =
        matches!(req.cmd.as_str(), "rsvp" | "create" | "update" | "restore") && result["event"].is_object();
    if !write && req.cmd != "remove" {
        return proto::send(line);
    }
    let mut s = lock();
    proto::send(line);
    if write {
        s.engine.mirror.patch(&result["event"]);
    }
    for (id, account) in s.removes.remove(&req.id.to_string()).unwrap_or_default() {
        s.engine.mirror.drop(&id, &account);
    }
    let now = s.now();
    let emits = s.engine.rebuild(now);
    emit(emits);
}

/// A failed `remove` drops nothing.
pub fn forget(req: &Req) {
    if req.cmd == "remove" {
        lock().removes.remove(&req.id.to_string());
    }
}
