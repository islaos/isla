//! Progress of jobs another program does (rclone for `driveCopy`): its
//! reported counters, the cancel check and the job's results.

use std::sync::atomic::Ordering;

use anyhow::Result;

use super::progress::Run;

/// Counters a job's program reported, all at once.
pub struct Report {
    pub bytes: u64,
    pub total_bytes: u64,
    pub files: u64,
    pub total_files: u64,
    pub current: String,
}

impl Run {
    /// Sets the counters from a report and sends a throttled event.
    pub fn report(&mut self, report: Report) {
        self.bytes = report.bytes;
        self.total_bytes = report.total_bytes;
        self.files = report.files;
        self.total_files = report.total_files;
        self.current = report.current;
        self.tick();
    }

    /// Whether the user cancelled the job, askable while `self` is
    /// borrowed elsewhere (by the program's progress handler).
    pub fn cancel_check(&self) -> impl Fn() -> bool + Send + use<> {
        let job = self.job.clone();
        move || job.cancelled.load(Ordering::SeqCst)
    }

    /// The error that ends a cancelled job as `cancelled`.
    pub fn stop(&self) -> Result<()> {
        self.check()
    }

    /// Adds a path to the job's `done.results`.
    pub fn add_result(&mut self, path: String) {
        self.results.push(path);
    }
}
