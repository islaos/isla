//! Starting a job on its own thread and ending it: the first and last
//! `job` events, the `Outcome`, and the trash watcher nudge.

use std::sync::Arc;

use anyhow::Result;
use serde_json::{Value, json};

use super::progress::{Cancelled, Run};
use super::registry::{Job, Policy, register, unregister};

/// Where job events go: stdout for real jobs, a test's collector in tests.
pub type Sink = Arc<dyn Fn(Value) + Send + Sync>;

/// How a job ended; the island reads it from the last event, tests from
/// here.
#[cfg_attr(not(test), allow(dead_code))]
#[derive(Debug)]
pub struct Outcome {
    pub state: &'static str,
    pub results: Vec<String>,
    pub error: String,
}

/// Starts a job on its own thread; returns its id for the reply.
pub fn spawn(
    kind: &'static str,
    policy: Policy,
    work: impl FnOnce(&mut Run) -> Result<()> + Send + 'static,
) -> u64 {
    let job = register();
    let id = job.id;
    let sink: Sink = Arc::new(|fields| crate::proto::event("job", fields));
    std::thread::spawn(move || {
        run(job, kind, policy, sink, work);
    });
    id
}

/// Runs `work` as job `job` on this thread and sends its last event.
pub(super) fn run(
    job: Arc<Job>,
    kind: &'static str,
    policy: Policy,
    sink: Sink,
    work: impl FnOnce(&mut Run) -> Result<()>,
) -> Outcome {
    let mut run = Run::new(job.clone(), kind, policy, sink);
    run.event("running", Value::Null);
    let result = work(&mut run);
    unregister(job.id);
    let outcome = match result {
        Ok(()) => {
            let results = std::mem::take(&mut run.results);
            run.event("done", json!({ "results": results }));
            Outcome { state: "done", results, error: String::new() }
        }
        Err(e) if e.is::<Cancelled>() => {
            run.event("cancelled", Value::Null);
            Outcome { state: "cancelled", results: run.results.clone(), error: String::new() }
        }
        Err(e) => {
            let error = format!("{e:#}");
            run.event("failed", json!({ "error": error }));
            Outcome { state: "failed", results: run.results.clone(), error }
        }
    };
    if matches!(kind, "trash" | "delete" | "restore" | "emptyTrash") {
        crate::fs::watch::trash_job_done();
    }
    outcome
}
