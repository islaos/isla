//! The System glance's sampler: `watch` and `unwatch` go to one thread that
//! samples the watched kinds on a deadline schedule and sends `sample`
//! events; idle, it blocks on its channel with no timer at all.
//! PROTOCOL.md, "System sampler".

mod cpu;
mod disks;
mod fake;
mod host;
mod kinds;
mod memory;
mod network;
mod nvml;
pub(crate) mod procs;
mod sysfs;
#[cfg(test)]
mod tests;
mod worker;

use std::sync::mpsc::{self, Sender};
use std::time::{Duration, Instant};

use serde_json::{Map, Value};

use crate::proto::Req;

pub use kinds::{Kinds, Watch, parse_watch};
pub use worker::Worker;

/// From idle, the first sample comes this long after the baselines.
const FIRST: Duration = Duration::from_millis(500);
/// Processes refresh at most every 2 s; a sample this close to it counts,
/// so timer jitter never skips one.
const PROCESSES_EVERY: Duration = Duration::from_millis(1750);
/// The first refresh after the baseline, at least this long after it.
const PROCESSES_FIRST: Duration = Duration::from_millis(1000);

/// Rounded to one decimal, as every float on the wire.
pub fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}

/// Where the samples come from: the host, or fake mode's synthetic world.
pub trait World {
    /// Logical CPUs.
    fn cores(&mut self) -> usize;
    /// Loads the GPU: its name, None when there is none.
    fn gpu(&mut self) -> Option<String>;
    /// Takes the readings later samples of the `added` kinds are deltas
    /// against; `old` is what was watched until now.
    fn baseline(&mut self, added: Kinds, old: Kinds, now: Instant);
    /// Adds the fields of these kinds (`gpu` only when it loaded).
    fn sample(&mut self, kinds: Kinds, now: Instant, out: &mut Map<String, Value>);
    /// Back to idle: every baseline and smoothing state dropped.
    fn reset(&mut self);
}

/// The environment's switches: `ISLA_SYSTEM_FAKE=1`, `ISLA_SYSTEM_GPU=0`.
#[derive(Clone, Copy, Debug)]
pub struct Config {
    pub fake: bool,
    pub gpu: bool,
}

impl Config {
    fn from_env() -> Config {
        let var = |name| std::env::var(name).ok();
        Config {
            fake: var("ISLA_SYSTEM_FAKE").is_some_and(|v| v == "1"),
            gpu: var("ISLA_SYSTEM_GPU").is_none_or(|v| v != "0"),
        }
    }
}

enum Msg {
    Watch(Req, Watch),
    Unwatch(Req),
}

pub struct Sampler {
    tx: Sender<Msg>,
}

/// Starts the sampler thread, idle until the first `watch`.
pub fn start() -> Sampler {
    let config = Config::from_env();
    let (tx, rx) = mpsc::channel();
    std::thread::spawn(move || Worker::new(config).run(&rx));
    Sampler { tx }
}

impl Sampler {
    /// Handles `watch` and `unwatch`; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        let msg = match req.cmd.as_str() {
            "watch" => match parse_watch(&req) {
                Ok(watch) => Msg::Watch(req, watch),
                Err(message) => {
                    req.fail("invalid", message);
                    return Ok(());
                }
            },
            "unwatch" => Msg::Unwatch(req),
            _ => return Err(req),
        };
        if let Err(mpsc::SendError(Msg::Watch(req, _) | Msg::Unwatch(req))) = self.tx.send(msg) {
            req.fail("failed", "the sampler stopped");
        }
        Ok(())
    }
}
