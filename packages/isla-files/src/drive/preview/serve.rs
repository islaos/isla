//! The `driveUrl` servers: one `rclone serve http` per account, started
//! on its first URL, started again if it died, and stopped once idle (no
//! `driveUrl` and no open connection, as `/proc/net/tcp` shows, for a while).

use std::collections::HashMap;
use std::ffi::OsString;
use std::sync::{Arc, LazyLock, Mutex, Once, TryLockError};
use std::time::{Duration, Instant};

use percent_encoding::{AsciiSet, NON_ALPHANUMERIC, utf8_percent_encode};

use super::super::rclone::{self, Failure};
use super::child::{self, Server};
use crate::fs::sys::lock;

/// A server this long without a `driveUrl` for its account, or a client
/// connected to it, stops.
const IDLE: Duration = Duration::from_secs(10 * 60);
/// How often the reaper looks for idle servers.
const REAP_EVERY: Duration = Duration::from_secs(30);

/// RFC 3986 unreserved characters stay; everything else is encoded.
const SEGMENT: &AsciiSet = &NON_ALPHANUMERIC.remove(b'-').remove(b'.').remove(b'_').remove(b'~');

/// `path` (inside a remote) with each segment percent-encoded.
pub fn encode_path(path: &str) -> String {
    path.split('/').map(|part| utf8_percent_encode(part, SEGMENT).to_string()).collect::<Vec<_>>().join("/")
}

/// Whether the kernel's TCP table (`/proc/net/tcp`'s text) has an
/// established connection (state 01) on local port `port`: a client
/// still reading from the server on it.
pub fn connected(table: &str, port: u16) -> bool {
    table.lines().skip(1).any(|line| {
        let mut fields = line.split_whitespace().skip(1);
        let local = fields.next().and_then(|addr| addr.rsplit_once(':'));
        let state = fields.nth(1);
        local.and_then(|(_, hex)| u16::from_str_radix(hex, 16).ok()) == Some(port) && state == Some("01")
    })
}

struct Slot {
    server: Server,
    used: Instant,
}

type Shared = Arc<Mutex<Option<Slot>>>;

/// The servers of one rclone binary, by remote.
pub struct Servers {
    bin: OsString,
    idle: Duration,
    slots: Mutex<HashMap<String, Shared>>,
}

impl Servers {
    pub fn new(bin: OsString, idle: Duration) -> Servers {
        Servers { bin, idle, slots: Mutex::default() }
    }

    /// The base URL of `remote`'s server, started when it is not running.
    /// Only that remote waits while its server starts.
    pub fn base(&self, remote: &str) -> Result<String, Failure> {
        let shared = lock(&self.slots).entry(remote.to_owned()).or_default().clone();
        let mut slot = lock(&shared);
        if let Some(running) = slot.as_mut()
            && running.server.alive()
        {
            running.used = Instant::now();
            return Ok(running.server.base());
        }
        *slot = None;
        let server = child::start(&self.bin, remote)?;
        let base = server.base();
        *slot = Some(Slot { server, used: Instant::now() });
        Ok(base)
    }

    /// Stops the servers dead or idle for `idle`; one with a client
    /// connected (a video playing, or paused with its connection open)
    /// counts as used now, and one still starting is left alone.
    pub fn reap(&self) {
        let table = std::fs::read_to_string("/proc/net/tcp").unwrap_or_default();
        let shared: Vec<Shared> = lock(&self.slots).values().cloned().collect();
        for one in shared {
            let mut slot = match one.try_lock() {
                Ok(slot) => slot,
                Err(TryLockError::Poisoned(poisoned)) => poisoned.into_inner(),
                Err(TryLockError::WouldBlock) => continue,
            };
            let Some(running) = slot.as_mut() else { continue };
            let alive = running.server.alive();
            if alive && connected(&table, running.server.port) {
                running.used = Instant::now();
            } else if !alive || running.used.elapsed() >= self.idle {
                *slot = None;
            }
        }
    }

    /// Whether `remote` has a server running (tests).
    #[cfg(test)]
    pub fn running(&self, remote: &str) -> bool {
        let shared = lock(&self.slots).get(remote).cloned();
        shared.is_some_and(|one| lock(&one).as_mut().is_some_and(|s| s.server.alive()))
    }
}

static SERVERS: LazyLock<Servers> = LazyLock::new(|| Servers::new(rclone::binary(), IDLE));

/// The URL of `path` inside `remote` on that account's server.
pub fn url(remote: &str, path: &str) -> Result<String, Failure> {
    static REAPER: Once = Once::new();
    REAPER.call_once(|| {
        std::thread::spawn(|| {
            loop {
                std::thread::sleep(REAP_EVERY);
                SERVERS.reap();
            }
        });
    });
    Ok(SERVERS.base(remote)? + &encode_path(path))
}
