//! The thread holding watch-ipn-bus: follows the stream, wakes the
//! refresher, and reconnects with a backoff.

use std::io::{BufRead, BufReader};
use std::sync::mpsc::{Receiver, RecvTimeoutError, Sender};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use super::{Conn, Sent, current, emit, lock};
use crate::tailscale::{WATCH, event, http};

const FIRST_RETRY: Duration = Duration::from_secs(1);
const LAST_RETRY: Duration = Duration::from_secs(30);

/// The thread holding watch-ipn-bus.
pub(super) struct Stream {
    pub(super) socket: Arc<str>,
    pub(super) generation: u64,
    pub(super) sent: Arc<Mutex<Sent>>,
    pub(super) conn: Arc<Mutex<Conn>>,
}

impl Stream {
    /// Follows the stream; when it ends, `unavailable` and a reconnect
    /// after 1, 2, 4 ... 30 s (1 again after a stream that delivered).
    pub(super) fn run(&self, stop: &Receiver<()>, wake: &Sender<()>) {
        let mut delay = FIRST_RETRY;
        loop {
            let mut delivered = false;
            let result = self.follow(wake, &mut delivered);
            lock(&self.conn).stream = None;
            if !current(&self.sent, self.generation) {
                return;
            }
            if let Err(error) = result {
                eprintln!("isla-system: tailscale watch: {error}");
            }
            emit(&self.sent, self.generation, event::unavailable());
            if delivered {
                delay = FIRST_RETRY;
            }
            if stop.recv_timeout(delay) != Err(RecvTimeoutError::Timeout) {
                return;
            }
            delay = (delay * 2).min(LAST_RETRY);
        }
    }

    /// One connection: a wake once it is up, then one per read that held a
    /// line. Lines are counted, never kept, so a large one costs nothing.
    fn follow(&self, wake: &Sender<()>, delivered: &mut bool) -> Result<(), http::Error> {
        let mut stream = http::connect(&self.socket)?;
        {
            let mut conn = lock(&self.conn);
            if conn.stopped {
                return Ok(());
            }
            conn.stream = Some(stream.try_clone()?);
        }
        http::send(&mut stream, "GET", WATCH, None)?;
        let mut reader = BufReader::new(stream);
        let status = http::head(&mut reader)?;
        if status != 200 {
            return Err(http::Error::Status(status));
        }
        let _ = wake.send(());
        loop {
            let buf = reader.fill_buf()?;
            if buf.is_empty() {
                return Ok(());
            }
            let (read, line) = (buf.len(), buf.contains(&b'\n'));
            reader.consume(read);
            if line {
                *delivered = true;
                let _ = wake.send(());
            }
        }
    }
}
