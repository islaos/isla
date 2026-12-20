//! Tests of the packed mounts: one start per account, the idle stop, a
//! restart after a death or a failed start, a busy mount and a job's hold
//! keeping it (with a stub), and the sandbox's restored stand-in (with the
//! real restic).

use std::path::PathBuf;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::time::{Duration, Instant};

use anyhow::bail;

use super::{Mounts, Served, fake, says_busy};

struct Stub {
    alive: Arc<AtomicBool>,
    stops: Arc<AtomicUsize>,
    busy: Arc<AtomicBool>,
}

impl Served for Stub {
    fn alive(&mut self) -> bool {
        self.alive.load(Ordering::SeqCst)
    }

    fn stop(&mut self) {
        self.stops.fetch_add(1, Ordering::SeqCst);
        self.alive.store(false, Ordering::SeqCst);
    }

    fn release(&mut self) -> bool {
        if self.busy.load(Ordering::SeqCst) {
            return false;
        }
        self.stop();
        true
    }
}

/// Mounts whose starts are counted; the last one's liveness and the
/// stops are shared; starts fail while `failing` is set, unmounts answer
/// busy while `busy` is.
struct Bench {
    mounts: Mounts,
    starts: Arc<AtomicUsize>,
    stops: Arc<AtomicUsize>,
    alive: Arc<AtomicBool>,
    failing: Arc<AtomicBool>,
    busy: Arc<AtomicBool>,
}

fn bench() -> Bench {
    let (starts, stops) = (Arc::new(AtomicUsize::new(0)), Arc::new(AtomicUsize::new(0)));
    let (alive, failing) = (Arc::new(AtomicBool::new(false)), Arc::new(AtomicBool::new(false)));
    let busy = Arc::new(AtomicBool::new(false));
    let (s, st, a, f, b) = (starts.clone(), stops.clone(), alive.clone(), failing.clone(), busy.clone());
    let start = move |remote: &str, path: &std::path::Path| -> anyhow::Result<Box<dyn Served>> {
        assert_eq!(path, PathBuf::from("/run/user/1000/isla/packed").join(remote));
        s.fetch_add(1, Ordering::SeqCst);
        if f.load(Ordering::SeqCst) {
            bail!("drive:offline");
        }
        a.store(true, Ordering::SeqCst);
        Ok(Box::new(Stub { alive: a.clone(), stops: st.clone(), busy: b.clone() }))
    };
    let mounts = Mounts::new("/run/user/1000/isla/packed".into(), Duration::from_secs(600), Box::new(start));
    Bench { mounts, starts, stops, alive, failing, busy }
}

#[test]
fn starts_once_and_stops_when_idle() {
    let b = bench();
    let t0 = Instant::now();
    let minutes = |m: u64| t0 + Duration::from_secs(m * 60);
    let path = b.mounts.mount("gdrive-pessoal", t0).unwrap();
    assert_eq!(path, PathBuf::from("/run/user/1000/isla/packed/gdrive-pessoal"));
    // The island calls again every minute while it shows the mount.
    for m in 1..5 {
        assert_eq!(b.mounts.mount("gdrive-pessoal", minutes(m)).unwrap(), path);
    }
    assert_eq!(b.starts.load(Ordering::SeqCst), 1);
    b.mounts.reap(minutes(13));
    assert_eq!(b.stops.load(Ordering::SeqCst), 0);
    b.mounts.reap(minutes(14));
    assert_eq!(b.stops.load(Ordering::SeqCst), 1);
    b.mounts.reap(minutes(20));
    assert_eq!(b.stops.load(Ordering::SeqCst), 1);
    // A later call mounts again.
    b.mounts.mount("gdrive-pessoal", minutes(30)).unwrap();
    assert_eq!(b.starts.load(Ordering::SeqCst), 2);
    // Each account has its own.
    b.mounts.mount("gdrive-trabalho", minutes(30)).unwrap();
    assert_eq!(b.starts.load(Ordering::SeqCst), 3);
}

#[test]
fn restarts_after_a_death_or_a_failed_start() {
    let b = bench();
    let t0 = Instant::now();
    b.mounts.mount("gdrive-pessoal", t0).unwrap();
    // restic died: the next call cleans up and starts it again.
    b.alive.store(false, Ordering::SeqCst);
    b.mounts.mount("gdrive-pessoal", t0).unwrap();
    assert_eq!((b.starts.load(Ordering::SeqCst), b.stops.load(Ordering::SeqCst)), (2, 1));
    // A dead one is cleaned up by the reaper too, before its idle time.
    b.alive.store(false, Ordering::SeqCst);
    b.mounts.reap(t0 + Duration::from_secs(1));
    assert_eq!(b.stops.load(Ordering::SeqCst), 2);
    // A failed start answers its error; the next call tries again.
    b.failing.store(true, Ordering::SeqCst);
    let failed = b.mounts.mount("gdrive-pessoal", t0).unwrap_err();
    assert_eq!(failed.to_string(), "drive:offline");
    b.failing.store(false, Ordering::SeqCst);
    b.mounts.mount("gdrive-pessoal", t0).unwrap();
    assert_eq!(b.starts.load(Ordering::SeqCst), 4);
}

mod holds;
