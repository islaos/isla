//! One worker thread per bus: a monitor takes one operation at a time, in
//! the order they came, and stdin never waits.

use std::collections::HashMap;
use std::sync::Mutex;
use std::sync::mpsc::{Receiver, Sender, channel};

use serde_json::{Value, json};

use super::controls::{self, Fail};
use super::fake::FakeMonitor;
use super::link::{self, Link};
use super::table::Control;
use crate::proto::Req;

/// A `monitorRead`, or a `monitorSet` when `change` is there.
pub struct Job {
    pub req: Req,
    pub change: Option<(&'static Control, Value)>,
}

pub struct Queues {
    /// Inside a sandbox every bus is a fake monitor: no device is opened.
    fake: bool,
    workers: Mutex<HashMap<u64, Sender<Job>>>,
}

impl Queues {
    pub fn new(fake: bool) -> Queues {
        Queues { fake, workers: Mutex::default() }
    }

    pub fn push(&self, bus: u64, job: Job) {
        let mut workers = self.workers.lock().unwrap_or_else(|e| e.into_inner());
        let worker = workers.entry(bus).or_insert_with(|| {
            let (sender, jobs) = channel();
            let fake = self.fake.then(FakeMonitor::new);
            std::thread::spawn(move || work(bus, fake, jobs));
            sender
        });
        // A worker ends only with the process.
        let _ = worker.send(job);
    }
}

fn work(bus: u64, mut fake: Option<FakeMonitor>, jobs: Receiver<Job>) {
    for Job { req, change } in jobs {
        let done = match &mut fake {
            Some(fake) => run(fake, true, change),
            // Opened and checked again each time: screens come and go.
            None => link::open(bus).and_then(|(mut link, aoc)| run(&mut link, aoc, change)),
        };
        match done {
            Ok(controls) => req.ok(json!({ "controls": controls })),
            Err(Fail { code, message }) => {
                if code == "failed" {
                    eprintln!("isla-system: monitor on bus {bus}: {message}");
                }
                req.fail(code, &message);
            }
        }
    }
}

/// Applies the change, if any, then reads every control again: one write can
/// move others.
fn run(link: &mut dyn Link, aoc: bool, change: Option<(&Control, Value)>) -> Result<Vec<Value>, Fail> {
    if let Some((control, value)) = change {
        controls::set(link, aoc, control, &value)?;
    }
    Ok(controls::read_all(link, aoc))
}
