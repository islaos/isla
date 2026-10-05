//! `Run`, the state of one job while its thread runs: byte and file
//! counters, throttled `job` events, the cancel check, and the wait for a
//! conflict answer.

use std::path::Path;
use std::sync::atomic::Ordering;
use std::sync::{Arc, PoisonError};
use std::time::{Duration, Instant};

use anyhow::Result;
use serde_json::{Value, json};

use super::registry::{Job, Policy};
use super::runner::Sink;
use super::tree::measure;
use crate::fs::sys::lock;

/// Progress events at most this often (plus every state change).
const TICK: Duration = Duration::from_millis(100);

/// The user cancelled; unwinds the job without an error message.
#[derive(Debug)]
pub(super) struct Cancelled;

impl std::fmt::Display for Cancelled {
    fn fmt(&self, f: &mut std::fmt::Formatter) -> std::fmt::Result {
        f.write_str("cancelled")
    }
}

impl std::error::Error for Cancelled {}

/// The state of one job while its thread runs.
pub struct Run {
    pub(super) job: Arc<Job>,
    pub(super) kind: &'static str,
    pub(super) sink: Sink,
    pub(super) policy: Policy,
    pub(super) bytes: u64,
    pub(super) total_bytes: u64,
    pub(super) files: u64,
    pub(super) total_files: u64,
    pub(super) current: String,
    pub(super) last: Instant,
    pub(super) results: Vec<String>,
}

impl Run {
    pub(super) fn new(job: Arc<Job>, kind: &'static str, policy: Policy, sink: Sink) -> Run {
        Run {
            job,
            kind,
            sink,
            policy,
            bytes: 0,
            total_bytes: 0,
            files: 0,
            total_files: 0,
            current: String::new(),
            last: Instant::now(),
            results: Vec::new(),
        }
    }

    pub(super) fn event(&mut self, state: &str, extra: Value) {
        let mut fields = json!({
            "job": self.job.id,
            "kind": self.kind,
            "state": state,
            "bytes": self.bytes,
            "totalBytes": self.total_bytes,
            "files": self.files,
            "totalFiles": self.total_files,
            "current": self.current,
            "error": "",
        });
        if let (Some(map), Value::Object(extra)) = (fields.as_object_mut(), extra) {
            map.extend(extra);
        }
        self.last = Instant::now();
        (self.sink)(fields);
    }

    pub(super) fn tick(&mut self) {
        if self.last.elapsed() >= TICK {
            self.event("running", Value::Null);
        }
    }

    pub(super) fn check(&self) -> Result<()> {
        if self.job.cancelled.load(Ordering::SeqCst) { Err(Cancelled.into()) } else { Ok(()) }
    }

    pub(super) fn set_current(&mut self, path: &Path) {
        self.current = path.to_string_lossy().into_owned();
        self.tick();
    }

    pub(super) fn add_bytes(&mut self, n: u64) {
        self.bytes += n;
        self.tick();
    }

    pub(super) fn file_done(&mut self) {
        self.files += 1;
        self.tick();
    }

    /// Counts a whole tree as done without touching it (skipped, renamed).
    pub(super) fn count_tree(&mut self, path: &Path) {
        let (bytes, files) = measure(path);
        self.bytes += bytes;
        self.files += files;
        self.tick();
    }

    /// What to do about `target` already existing for `source`.
    pub(super) fn decide(&mut self, source: &Path, target: &Path) -> Result<Policy> {
        if self.policy != Policy::Ask {
            return Ok(self.policy);
        }
        let entry = |p: &Path| crate::entry::entry(p, true).unwrap_or(Value::Null);
        self.event("conflict", json!({ "source": entry(source), "target": entry(target) }));
        let job = self.job.clone();
        let mut answer = lock(&job.answer);
        let (policy, all) = loop {
            if job.cancelled.load(Ordering::SeqCst) {
                return Err(Cancelled.into());
            }
            if let Some(answer) = answer.take() {
                break answer;
            }
            answer = job.wake.wait(answer).unwrap_or_else(PoisonError::into_inner);
        };
        drop(answer);
        if all {
            self.policy = policy;
        }
        self.event("running", Value::Null);
        Ok(policy)
    }
}
