//! The Tailscale watch: one thread holds tailscaled's watch-ipn-bus stream
//! and wakes a refresher, which looks at status and prefs and sends the
//! `tailscale` event when it changed. At rest no thread runs and no socket
//! is open.

use std::io::{BufRead, BufReader};
use std::net::Shutdown;
use std::os::unix::net::UnixStream;
use std::sync::mpsc::{self, Receiver, RecvTimeoutError, Sender};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::Duration;

use serde_json::Value;

use super::{PREFS, STATUS, User, WATCH, event, http};
use crate::proto;

/// A burst of notifications within this is one look.
const SETTLE: Duration = Duration::from_millis(150);
const FIRST_RETRY: Duration = Duration::from_secs(1);
const LAST_RETRY: Duration = Duration::from_secs(30);

/// What was sent, and the session allowed to send: a stale session's late
/// look is dropped under the same lock that unwatch takes.
#[derive(Default)]
struct Sent {
    generation: u64,
    last: Option<Value>,
}

/// The stream of a session, for unwatch to shut down.
#[derive(Default)]
struct Conn {
    stopped: bool,
    stream: Option<UnixStream>,
}

struct Session {
    /// Dropped by unwatch: the backoff sleep ends at once.
    _stop: Sender<()>,
    conn: Arc<Mutex<Conn>>,
}

pub struct Watcher {
    sent: Arc<Mutex<Sent>>,
    session: Mutex<Option<Session>>,
    user: Arc<User>,
}

fn lock<T>(mutex: &Mutex<T>) -> MutexGuard<'_, T> {
    mutex.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

/// Sends `value` if `generation` is still the watched one and it differs
/// from the last event sent.
fn emit(sent: &Mutex<Sent>, generation: u64, value: Value) {
    let mut sent = lock(sent);
    if sent.generation == generation && sent.last.as_ref() != Some(&value) {
        proto::event("tailscale", value.clone());
        sent.last = Some(value);
    }
}

fn current(sent: &Mutex<Sent>, generation: u64) -> bool {
    lock(sent).generation == generation
}

impl Watcher {
    pub fn new(user: Arc<User>) -> Watcher {
        Watcher { sent: Arc::default(), session: Mutex::new(None), user }
    }

    /// Starts a session unless one runs.
    pub fn watch(&self, socket: &Arc<str>) {
        let mut session = lock(&self.session);
        if session.is_some() {
            return;
        }
        let generation = self.forget();
        let (stop, stopped) = mpsc::channel();
        let (wake, woken) = mpsc::channel();
        let conn = Arc::new(Mutex::new(Conn::default()));
        let stream =
            Stream { socket: socket.clone(), generation, sent: self.sent.clone(), conn: conn.clone() };
        std::thread::spawn(move || stream.run(&stopped, &wake));
        let (socket, sent, user) = (socket.clone(), self.sent.clone(), self.user.clone());
        std::thread::spawn(move || refresh(&socket, generation, &sent, &woken, &user));
        *session = Some(Session { _stop: stop, conn });
    }

    /// Ends the session: the stream's blocked read returns and both
    /// threads exit; the next watch sends its first event again.
    pub fn unwatch(&self) {
        let Some(session) = lock(&self.session).take() else { return };
        self.forget();
        let mut conn = lock(&session.conn);
        conn.stopped = true;
        if let Some(stream) = conn.stream.take() {
            let _ = stream.shutdown(Shutdown::Both);
        }
    }

    /// A new generation, nothing sent in it yet.
    fn forget(&self) -> u64 {
        let mut sent = lock(&self.sent);
        sent.generation += 1;
        sent.last = None;
        sent.generation
    }
}

/// The thread holding watch-ipn-bus.
struct Stream {
    socket: Arc<str>,
    generation: u64,
    sent: Arc<Mutex<Sent>>,
    conn: Arc<Mutex<Conn>>,
}

impl Stream {
    /// Follows the stream; when it ends, `unavailable` and a reconnect
    /// after 1, 2, 4 ... 30 s (1 again after a stream that delivered).
    fn run(&self, stop: &Receiver<()>, wake: &Sender<()>) {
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

/// The refresher: each wake, after the settle, one look at status and
/// prefs. It ends with the stream thread (its sender dropped).
fn refresh(socket: &str, generation: u64, sent: &Mutex<Sent>, woken: &Receiver<()>, user: &User) {
    while woken.recv().is_ok() {
        std::thread::sleep(SETTLE);
        while woken.try_recv().is_ok() {}
        if !current(sent, generation) {
            return;
        }
        match look(socket, user) {
            Ok(value) => emit(sent, generation, value),
            Err(error) => eprintln!("isla-system: tailscale status: {error}"),
        }
    }
}

fn look(socket: &str, user: &User) -> Result<Value, String> {
    let status = get(socket, STATUS)?;
    let prefs = get(socket, PREFS)?;
    Ok(event::build(&status, event::is_operator(&prefs, user.uid, &user.name)))
}

fn get(socket: &str, path: &str) -> Result<Value, String> {
    let response = http::request(socket, "GET", path, None).map_err(|error| error.to_string())?;
    if response.status != 200 {
        return Err(format!("{path}: HTTP {}: {}", response.status, response.first_line()));
    }
    serde_json::from_slice(&response.body).map_err(|error| format!("{path}: {error}"))
}
