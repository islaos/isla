//! The Tailscale watch: one thread holds tailscaled's watch-ipn-bus stream
//! and wakes a refresher, which looks at status and prefs and sends the
//! `tailscale` event when it changed. At rest no thread runs and no socket
//! is open.

mod refresh;
mod stream;

use std::net::Shutdown;
use std::os::unix::net::UnixStream;
use std::sync::mpsc::{self, Sender};
use std::sync::{Arc, Mutex, MutexGuard};

use serde_json::Value;

use super::User;
use crate::proto;
use refresh::refresh;
use stream::Stream;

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
