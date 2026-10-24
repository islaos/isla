//! The System glance's sampler: `watch` and `unwatch` go to one thread that
//! samples the watched kinds on a deadline schedule and sends `sample`
//! events; idle, it blocks on its channel with no timer at all.
//! PROTOCOL.md, "System sampler".

mod cpu;
mod disks;
mod fake;
mod host;
mod memory;
mod network;
mod nvml;
pub(crate) mod procs;
mod sysfs;
#[cfg(test)]
mod tests;

use std::sync::mpsc::{self, Receiver, RecvTimeoutError, Sender};
use std::time::{Duration, Instant};

use serde_json::{Map, Value, json};

use crate::proto::{self, Req};

/// From idle, the first sample comes this long after the baselines.
const FIRST: Duration = Duration::from_millis(500);
const DEFAULT_INTERVAL: f64 = 2000.0;
/// Processes refresh at most every 2 s; a sample this close to it counts,
/// so timer jitter never skips one.
const PROCESSES_EVERY: Duration = Duration::from_millis(1750);
/// The first refresh after the baseline, at least this long after it.
const PROCESSES_FIRST: Duration = Duration::from_millis(1000);

/// A set of the kinds a watch asks for.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Kinds(u8);

impl Kinds {
    pub const CPU: Kinds = Kinds(1);
    pub const MEMORY: Kinds = Kinds(2);
    pub const DISKS: Kinds = Kinds(4);
    pub const NETWORK: Kinds = Kinds(8);
    pub const GPU: Kinds = Kinds(16);
    pub const SENSORS: Kinds = Kinds(32);
    pub const LOAD: Kinds = Kinds(64);
    pub const PROCESSES: Kinds = Kinds(128);
    const NAMES: [(&str, Kinds); 8] = [
        ("cpu", Kinds::CPU),
        ("memory", Kinds::MEMORY),
        ("disks", Kinds::DISKS),
        ("network", Kinds::NETWORK),
        ("gpu", Kinds::GPU),
        ("sensors", Kinds::SENSORS),
        ("load", Kinds::LOAD),
        ("processes", Kinds::PROCESSES),
    ];

    pub fn has(self, kind: Kinds) -> bool {
        self.0 & kind.0 != 0
    }

    pub fn with(self, kind: Kinds) -> Kinds {
        Kinds(self.0 | kind.0)
    }

    pub fn without(self, kind: Kinds) -> Kinds {
        Kinds(self.0 & !kind.0)
    }

    /// A non-empty array of known kind names; None for anything else.
    pub fn parse(value: Option<&Value>) -> Option<Kinds> {
        let list = value?.as_array().filter(|list| !list.is_empty())?;
        list.iter().try_fold(Kinds::default(), |kinds, name| {
            let name = name.as_str()?;
            let (_, kind) = Kinds::NAMES.iter().find(|(known, _)| *known == name)?;
            Some(kinds.with(*kind))
        })
    }
}

/// What a `watch` asks for.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Watch {
    pub kinds: Kinds,
    pub interval: Duration,
}

/// `watch {kinds, interval}`: the interval clamped to 500..10000 ms, 2000
/// when missing.
pub fn parse_watch(req: &Req) -> Result<Watch, &'static str> {
    let kinds = Kinds::parse(req.get("kinds")).ok_or("kinds must be a non-empty list of known kinds")?;
    let ms = match req.get("interval") {
        None => DEFAULT_INTERVAL,
        Some(value) => value.as_f64().ok_or("interval must be a number")?,
    };
    let interval = Duration::from_millis(ms.clamp(500.0, 10_000.0) as u64);
    Ok(Watch { kinds, interval })
}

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
    /// Takes the readings later samples of these kinds are deltas against.
    fn baseline(&mut self, kinds: Kinds, now: Instant);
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

    fn run(mut self, rx: &Receiver<Msg>) {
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
