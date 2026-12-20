//! The sampler thread's state: the watch in force, its schedule and the
//! `World` it samples.

use std::sync::mpsc::{Receiver, RecvTimeoutError};
use std::time::Instant;

use serde_json::{Map, Value, json};

use super::{Config, FIRST, Kinds, Msg, PROCESSES_EVERY, PROCESSES_FIRST, Watch, World, fake, host};
use crate::proto;

struct Running {
    watch: Watch,
    next: Instant,
    processes_at: Instant,
}

/// The sampler thread's state.
pub struct Worker {
    world: Box<dyn World>,
    gpu_allowed: bool,
    /// None until a watch first asks for `gpu`; then the GPU's name, if any.
    gpu: Option<Option<String>>,
    running: Option<Running>,
}

impl Worker {
    pub fn new(config: Config) -> Worker {
        let world: Box<dyn World> = if config.fake {
            Box::new(fake::Fake::new(Instant::now()))
        } else {
            Box::new(host::Host::default())
        };
        Worker { world, gpu_allowed: config.gpu, gpu: None, running: None }
    }

    pub(super) fn run(mut self, rx: &Receiver<Msg>) {
        loop {
            let msg = match &self.running {
                None => match rx.recv() {
                    Ok(msg) => Some(msg),
                    Err(_) => return,
                },
                Some(running) => {
                    match rx.recv_timeout(running.next.saturating_duration_since(Instant::now())) {
                        Ok(msg) => Some(msg),
                        Err(RecvTimeoutError::Timeout) => None,
                        Err(RecvTimeoutError::Disconnected) => return,
                    }
                }
            };
            match msg {
                Some(Msg::Watch(req, watch)) => req.ok(self.watch(watch, Instant::now())),
                Some(Msg::Unwatch(req)) => {
                    self.unwatch();
                    req.ok(json!({}));
                }
                None => proto::event("sample", self.tick(Instant::now())),
            }
        }
    }

    /// Applies a watch in place and returns the reply.
    pub fn watch(&mut self, watch: Watch, now: Instant) -> Value {
        if watch.kinds.has(Kinds::GPU) && self.gpu_allowed && self.gpu.is_none() {
            self.gpu = Some(self.world.gpu());
        }
        let old = self.running.as_ref().map_or(Kinds::default(), |running| running.watch.kinds);
        let added = Kinds(watch.kinds.0 & !old.0);
        self.world.baseline(added, now);
        match &mut self.running {
            Some(running) => {
                if added.has(Kinds::PROCESSES) {
                    running.processes_at = processes_start(now);
                }
                // New kinds report 500 ms after their baselines, never on a
                // deadline a few ms away (a rate over a few ms is a spike);
                // a shorter interval takes effect at once.
                if added != Kinds::default() {
                    running.next = now + FIRST;
                }
                running.next = running.next.min(now + watch.interval);
                running.watch = watch;
            }
            None => {
                let processes_at = processes_start(now);
                self.running = Some(Running { watch, next: now + FIRST, processes_at });
            }
        }
        let name = self.gpu_name();
        json!({ "gpu": name.is_some(), "gpuName": name.unwrap_or(""), "cores": self.world.cores() })
    }

    pub fn unwatch(&mut self) {
        self.running = None;
        self.world.reset();
    }

    /// When the next sample is due; None while idle.
    #[cfg(test)]
    pub fn next(&self) -> Option<Instant> {
        self.running.as_ref().map(|running| running.next)
    }

    /// Takes one sample and moves the deadline on by one interval.
    pub fn tick(&mut self, now: Instant) -> Value {
        let Some(running) = &mut self.running else { return Value::Null };
        let interval = running.watch.interval;
        let mut kinds = running.watch.kinds;
        if kinds.has(Kinds::PROCESSES) {
            if now.saturating_duration_since(running.processes_at) >= PROCESSES_EVERY {
                running.processes_at = now;
            } else {
                kinds = kinds.without(Kinds::PROCESSES);
            }
        }
        running.next += interval;
        if running.next <= now {
            // Asleep or stalled: skip the missed ticks instead of bursting.
            running.next = now + interval;
        }
        let mut out = Map::new();
        out.insert("interval".into(), json!(interval.as_millis() as u64));
        if kinds.has(Kinds::GPU) && self.gpu_name().is_none() {
            out.insert("gpu".into(), Value::Null);
            kinds = kinds.without(Kinds::GPU);
        }
        self.world.sample(kinds, now, &mut out);
        Value::Object(out)
    }

    fn gpu_name(&self) -> Option<&str> {
        self.gpu.as_ref().and_then(Option::as_deref)
    }
}

/// The processes' first refresh comes 1 s after their baseline, then every
/// 2 s: the card fills its list sooner than a full period.
fn processes_start(now: Instant) -> Instant {
    now.checked_sub(PROCESSES_EVERY - PROCESSES_FIRST).unwrap_or(now)
}
