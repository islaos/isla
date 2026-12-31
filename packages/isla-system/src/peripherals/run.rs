//! The thread that owns the devices. It sleeps in `poll` on the nodes, on
//! `/dev` and on the requests, and looks at batteries every few minutes.

use std::os::fd::{AsRawFd, OwnedFd};
use std::sync::Mutex;
use std::sync::mpsc::{Receiver, Sender, channel};
use std::time::{Duration, Instant};

use serde_json::json;

use super::host::{Host, poll};
use super::hub::Hub;
use super::store::{Store, default_path};
use crate::proto::{self, Req};
use crate::sandbox;
use crate::workshop::watch::pipe;

const TICK: Duration = Duration::from_secs(300);
/// Notices come in bursts: one look once they stop.
const SETTLE: Duration = Duration::from_millis(200);

struct Thread {
    requests: Sender<Req>,
    wake: OwnedFd,
}

#[derive(Default)]
pub struct Peripherals {
    thread: Mutex<Option<Thread>>,
}

/// Starts at once only when something is remembered, so that it is applied
/// again; else at the first request.
pub fn start() -> Peripherals {
    let peripherals = Peripherals::default();
    if !Store::load(default_path()).is_empty() {
        let mut slot = peripherals.thread.lock().unwrap_or_else(|e| e.into_inner());
        *slot = spawn();
    }
    peripherals
}

impl Peripherals {
    /// Handles `peripheralsWatch` and `peripheralSet`; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        if !matches!(req.cmd.as_str(), "peripheralsWatch" | "peripheralSet") {
            return Err(req);
        }
        let mut slot = self.thread.lock().unwrap_or_else(|e| e.into_inner());
        if slot.is_none() {
            *slot = spawn();
        }
        let Some(thread) = slot.as_ref() else {
            req.fail("failed", "no peripherals thread");
            return Ok(());
        };
        if let Err(lost) = thread.requests.send(req) {
            lost.0.fail("failed", "the peripherals thread ended");
        }
        // SAFETY: one byte from a valid buffer to an owned pipe.
        let _ = unsafe { libc::write(thread.wake.as_raw_fd(), b"x".as_ptr().cast(), 1) };
        Ok(())
    }
}

fn spawn() -> Option<Thread> {
    let (read, wake) = pipe().map_err(|e| eprintln!("isla-system: peripherals: {e}")).ok()?;
    let (requests, inbox) = channel();
    std::thread::spawn(move || run(&inbox, &read));
    Some(Thread { requests, wake })
}

fn run(inbox: &Receiver<Req>, wake: &OwnedFd) {
    let mut hub = Hub::new(Store::load(default_path()));
    let mut host = if sandbox::owned() { Host::fake(&mut hub) } else { Host::real(&mut hub) };
    let mut tick = Instant::now() + TICK;
    loop {
        for req in inbox.try_iter() {
            answer(&mut hub, req);
        }
        hub.settle();
        if let Some(event) = hub.changed() {
            proto::event("peripherals", event);
        }
        let left = tick.saturating_duration_since(Instant::now());
        if poll(&mut hub, &mut host, wake, left) {
            std::thread::sleep(SETTLE);
            host.gather(&mut hub);
        }
        if Instant::now() >= tick {
            hub.tick();
            tick = Instant::now() + TICK;
        }
    }
}

fn answer(hub: &mut Hub, req: Req) {
    if req.cmd == "peripheralsWatch" {
        let Some(on) = req.bool("on") else { return req.fail("invalid", "on: not a boolean") };
        req.ok(json!({ "watching": on }));
        return hub.watch(on);
    }
    // The device is `device`: `id` is the request's own.
    let (Some(id), Some(control), Some(value)) = (req.str("device"), req.str("control"), req.get("value"))
    else {
        return req.fail("invalid", "device, control and value are required");
    };
    let (id, control, value) = (id.to_string(), control.to_string(), value.clone());
    match hub.set(&id, &control, &value) {
        Ok(controls) => req.ok(json!({ "controls": controls })),
        Err((code, message)) => req.fail(code, &message),
    }
}
