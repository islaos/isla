//! One worker thread per bus: a monitor takes one operation at a time, in
//! the order they came, and stdin never waits.

use std::collections::HashMap;
use std::sync::Mutex;
use std::sync::mpsc::{Receiver, Sender, channel};

use serde_json::json;

use super::controls::Fail;
use super::desk::Desk;
use super::link;
use super::session::{Action, Session};
use crate::proto::Req;

/// A `monitorRead` or a `monitorSet`.
pub struct Job {
    pub req: Req,
    pub action: Action,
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
            let fake = self.fake.then(|| Desk::new(bus));
            std::thread::spawn(move || work(bus, fake, jobs));
            sender
        });
        // A worker ends only with the process.
        let _ = worker.send(job);
    }
}

fn work(bus: u64, mut fake: Option<Desk>, jobs: Receiver<Job>) {
    let mut session = Session::default();
    for Job { req, action } in jobs {
        let done = match &mut fake {
            Some(desk) => desk.run(&mut session, &action),
            // Opened and checked again each time: screens come and go.
            None => link::open(bus).and_then(|(mut link, aoc)| session.run(&mut link, aoc, &action)),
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
