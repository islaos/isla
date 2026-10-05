//! The registry of running jobs: ids, the cancel flag, and the conflict
//! answers (`Policy`) that `resolve` hands to a waiting job.

use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Condvar, LazyLock, Mutex};

use anyhow::{Result, anyhow, bail};

use crate::fs::sys::lock;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Policy {
    Ask,
    Replace,
    Skip,
    Rename,
}

impl Policy {
    pub fn parse(text: &str) -> Result<Policy> {
        Ok(match text {
            "ask" => Policy::Ask,
            "replace" => Policy::Replace,
            "skip" => Policy::Skip,
            "rename" => Policy::Rename,
            other => bail!("unknown conflict policy `{other}`"),
        })
    }
}

/// A running job as other threads see it: the cancel flag and the slot a
/// `resolve` answer lands in.
pub struct Job {
    pub(super) id: u64,
    pub(super) cancelled: AtomicBool,
    pub(super) answer: Mutex<Option<(Policy, bool)>>,
    pub(super) wake: Condvar,
}

static JOBS: LazyLock<Mutex<HashMap<u64, Arc<Job>>>> = LazyLock::new(Default::default);

pub(super) fn register() -> Arc<Job> {
    let job = Arc::new(Job {
        id: crate::proto::next_id(),
        cancelled: AtomicBool::new(false),
        answer: Mutex::new(None),
        wake: Condvar::new(),
    });
    lock(&JOBS).insert(job.id, job.clone());
    job
}

/// Drops a finished job so later `cancel` and `resolve` calls fail.
pub(super) fn unregister(id: u64) {
    lock(&JOBS).remove(&id);
}

fn lookup(id: u64) -> Result<Arc<Job>> {
    lock(&JOBS).get(&id).cloned().ok_or_else(|| anyhow!("no job {id}"))
}

pub fn cancel(id: u64) -> Result<()> {
    let job = lookup(id)?;
    job.cancelled.store(true, Ordering::SeqCst);
    // Take the lock so a job between its check and its wait cannot miss it.
    let _guard = lock(&job.answer);
    job.wake.notify_all();
    Ok(())
}

/// Answers a job's conflict: `action` is `replace`, `skip`, `rename` or
/// `cancel`; `all` applies it to every later conflict of the job.
pub fn resolve(id: u64, action: &str, all: bool) -> Result<()> {
    if action == "cancel" {
        return cancel(id);
    }
    let policy = Policy::parse(action)?;
    if policy == Policy::Ask {
        bail!("`ask` is not an answer");
    }
    let job = lookup(id)?;
    *lock(&job.answer) = Some((policy, all));
    job.wake.notify_all();
    Ok(())
}
