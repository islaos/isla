//! The thumbnail work queue and its low priority worker threads, which
//! emit one `thumb` event per finished (or dropped) request.

use std::collections::{HashSet, VecDeque};
use std::path::{Path, PathBuf};
use std::sync::{Condvar, LazyLock, Mutex, Once};

use serde_json::json;

use super::Size;
use super::cache::cache_root;
use super::generate::make;

/// Workers making thumbnails in parallel.
const WORKERS: usize = 3;
/// Jobs waiting at most. Past it the oldest are dropped (a folder scrolled
/// past long ago), each with a `dropped` event so the island asks again
/// if it shows that file again.
const MAX_WAITING: usize = 256;

/// Pending work. `queued` holds every (path, size) waiting or in progress,
/// so asking again for one of them adds nothing: its event is coming.
pub(super) struct Queue {
    state: Mutex<State>,
    wake: Condvar,
}

#[derive(Default)]
struct State {
    jobs: VecDeque<(PathBuf, Size)>,
    queued: HashSet<(PathBuf, Size)>,
}

pub(super) static QUEUE: LazyLock<Queue> =
    LazyLock::new(|| Queue { state: Mutex::new(State::default()), wake: Condvar::new() });

/// The workers start with the first request, not with the core.
pub(super) fn start_workers() {
    static STARTED: Once = Once::new();
    STARTED.call_once(|| {
        for n in 0..WORKERS {
            let spawned = std::thread::Builder::new().name(format!("thumbs-{n}")).spawn(worker);
            if let Err(error) = spawned {
                eprintln!("isla-files: cannot start a thumbnail worker: {error}");
            }
        }
    });
}

impl Queue {
    pub(super) fn push(&self, paths: impl Iterator<Item = PathBuf>, size: Size) {
        let mut state = self.state.lock().unwrap_or_else(|e| e.into_inner());
        for path in paths {
            if state.queued.insert((path.clone(), size)) {
                state.jobs.push_back((path, size));
            }
        }
        let excess = state.jobs.len().saturating_sub(MAX_WAITING);
        let dropped: Vec<_> = state.jobs.drain(..excess).collect();
        for job in &dropped {
            state.queued.remove(job);
        }
        drop(state);
        self.wake.notify_all();
        for (path, size) in dropped {
            let path = path.to_string_lossy();
            crate::proto::event(
                "thumb",
                json!({"path": path, "size": size.dir(), "thumb": "", "dropped": true}),
            );
        }
    }

    fn pop(&self) -> (PathBuf, Size) {
        let mut state = self.state.lock().unwrap_or_else(|e| e.into_inner());
        loop {
            if let Some(job) = state.jobs.pop_front() {
                return job;
            }
            state = self.wake.wait(state).unwrap_or_else(|e| e.into_inner());
        }
    }

    fn done(&self, path: &Path, size: Size) {
        let mut state = self.state.lock().unwrap_or_else(|e| e.into_inner());
        state.queued.remove(&(path.to_path_buf(), size));
    }
}

fn worker() {
    // Thumbnails are background work: lower this thread (Linux nice values
    // are per thread) and with it the ffmpeg and pdftoppm it starts.
    // SAFETY: plain syscalls on the calling thread.
    unsafe {
        libc::setpriority(libc::PRIO_PROCESS, libc::gettid() as libc::id_t, 10);
    }
    let queue = &*QUEUE;
    let root = cache_root();
    loop {
        let (path, size) = queue.pop();
        let thumb = make(&path, size, &root);
        queue.done(&path, size);
        crate::proto::event(
            "thumb",
            json!({
                "path": path.to_string_lossy(),
                "size": size.dir(),
                "thumb": thumb.as_deref().map(Path::to_string_lossy).unwrap_or_default(),
            }),
        );
    }
}
