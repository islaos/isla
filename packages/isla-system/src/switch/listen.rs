//! The switch socket: binding it, accepting at most 8 writers at once
//! (a new one evicts the oldest that has not said anything yet), and each
//! connection's reader, which only parses and updates the run.

use std::collections::{BTreeMap, HashMap, HashSet};
use std::fs::{self, DirBuilder, Permissions};
use std::io::{self, BufRead, BufReader, ErrorKind};
use std::net::Shutdown;
use std::os::unix::fs::{DirBuilderExt, PermissionsExt};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::Path;
use std::sync::{Arc, Mutex, PoisonError};
use std::time::{Duration, Instant};

use super::Shared;
use super::nix::{self, BUILDS, COPY_PATHS, Line};
use super::run::{Kind, Run};

const MAX_CONNS: usize = 8;
/// A longer line is skipped whole.
const MAX_LINE: usize = 64 << 10;
/// Open builds and copy activities followed per connection; nix has a
/// handful, so more is a writer that is not nix.
const MAX_ACTIVITIES: usize = 256;
/// A connection that has not sent a nix line or a marker yet is dropped
/// after this. Long enough for nix's first line after evaluating a whole
/// system; until then it is also the first evicted when the slots are full.
const FIRST_LINE: Duration = Duration::from_secs(15 * 60);

/// The connections being read, by id, and the ones that have not joined
/// (sent a nix line or a marker) yet, oldest first, with a handle to shut
/// them down.
#[derive(Default)]
pub struct Slots {
    readers: HashSet<u64>,
    waiting: BTreeMap<u64, UnixStream>,
}

impl Slots {
    /// Takes a slot for `id`: a free one, else the oldest waiting
    /// connection's (shut down, so its reader ends); false when every slot
    /// belongs to a writer that joined.
    pub fn admit(&mut self, id: u64, stream: &UnixStream) -> bool {
        if self.readers.len() >= MAX_CONNS {
            let Some((oldest, handle)) = self.waiting.pop_first() else { return false };
            let _ = handle.shutdown(Shutdown::Both);
            self.readers.remove(&oldest);
        }
        self.readers.insert(id);
        if let Ok(handle) = stream.try_clone() {
            self.waiting.insert(id, handle);
        }
        true
    }

    pub fn joined(&mut self, id: u64) {
        self.waiting.remove(&id);
    }

    /// The reader of `id` ended (an evicted one already gave its slot).
    pub fn left(&mut self, id: u64) {
        self.waiting.remove(&id);
        self.readers.remove(&id);
    }
}

type SharedSlots = Arc<Mutex<Slots>>;

fn lock(slots: &SharedSlots) -> std::sync::MutexGuard<'_, Slots> {
    slots.lock().unwrap_or_else(PoisonError::into_inner)
}

/// The parent made 0700 if missing, a stale file removed, then bound and
/// made 0600.
pub fn bind(path: &Path) -> io::Result<UnixListener> {
    if let Some(dir) = path.parent().filter(|dir| !dir.exists()) {
        DirBuilder::new().recursive(true).mode(0o700).create(dir)?;
    }
    match fs::remove_file(path) {
        Err(error) if error.kind() != ErrorKind::NotFound => return Err(error),
        _ => {}
    }
    let listener = UnixListener::bind(path)?;
    fs::set_permissions(path, Permissions::from_mode(0o600))?;
    Ok(listener)
}

/// Blocks on accept for the life of the process.
pub fn accept(listener: &UnixListener, shared: &Arc<Shared>) {
    let slots = SharedSlots::default();
    let mut next_id = 0u64;
    for stream in listener.incoming() {
        let stream = match stream {
            Ok(stream) => stream,
            Err(error) => {
                eprintln!("isla-system: switch socket: {error}");
                continue;
            }
        };
        next_id += 1;
        if !lock(&slots).admit(next_id, &stream) {
            continue;
        }
        let (id, shared, slots) = (next_id, shared.clone(), slots.clone());
        std::thread::spawn(move || serve(stream, id, &shared, &slots));
    }
}

/// Reads one connection to its end. nix writes its log with blocking
/// writes, so this drains whatever comes and never waits on stdout. Until
/// a line parses (a nix action or a marker), the connection keeps its
/// first line timeout and may be evicted; a marker is the whole of its
/// connection, which closes after it.
fn serve(stream: UnixStream, conn: u64, shared: &Shared, slots: &SharedSlots) {
    let _ = stream.set_read_timeout(Some(FIRST_LINE));
    let mut reader = BufReader::new(stream);
    let mut activities = HashMap::new();
    let mut line = Vec::new();
    let mut joined = false;
    loop {
        match read_line(&mut reader, &mut line, MAX_LINE) {
            Ok(Some(true)) => {
                let Some(parsed) = nix::parse(&line) else { continue };
                if !joined {
                    joined = true;
                    lock(slots).joined(conn);
                    let _ = reader.get_ref().set_read_timeout(None);
                }
                let marker = matches!(parsed, Line::Start | Line::End(_));
                shared.update(|run| apply(run, conn, &mut activities, parsed, Instant::now()));
                if marker {
                    break;
                }
            }
            Ok(Some(false)) => {}
            Ok(None) | Err(_) => break,
        }
    }
    lock(slots).left(conn);
    shared.update(|run| run.closed(conn, Instant::now()));
}

/// One parsed line of connection `conn`, whose activities' types are in
/// `activities`.
pub fn apply(run: &mut Run, conn: u64, activities: &mut HashMap<u64, u64>, line: Line, now: Instant) {
    match line {
        Line::Start => return run.start(true, now),
        Line::End(status) => return run.end(status, now),
        _ => run.nix(conn, now),
    }
    match line {
        Line::Activity { id, kind } => {
            if (kind == BUILDS || kind == COPY_PATHS) && activities.len() < MAX_ACTIVITIES {
                activities.insert(id, kind);
            }
        }
        Line::Progress { id, done, expected } => {
            let kind = match activities.get(&id) {
                Some(&BUILDS) => Kind::Builds,
                Some(&COPY_PATHS) => Kind::Downloads,
                _ => return,
            };
            run.progress(conn, id, kind, done, expected);
        }
        Line::Stop { id } => {
            activities.remove(&id);
            run.stopped(conn, id);
        }
        Line::Error(text) => run.error(text),
        Line::Start | Line::End(_) | Line::Other => {}
    }
}

/// One line into `line`, without its newline: Some(true); Some(false)
/// when it was longer than `cap` (the rest skipped up to the newline);
/// None at the end.
pub fn read_line<R: BufRead>(reader: &mut R, line: &mut Vec<u8>, cap: usize) -> io::Result<Option<bool>> {
    line.clear();
    let mut fits = true;
    loop {
        let buf = match reader.fill_buf() {
            Ok(buf) => buf,
            Err(error) if error.kind() == ErrorKind::Interrupted => continue,
            Err(error) => return Err(error),
        };
        if buf.is_empty() {
            return Ok((!line.is_empty() || !fits).then_some(fits));
        }
        let newline = buf.iter().position(|&byte| byte == b'\n');
        let chunk = &buf[..newline.unwrap_or(buf.len())];
        if fits && line.len() + chunk.len() <= cap {
            line.extend_from_slice(chunk);
        } else {
            fits = false;
            line.clear();
        }
        let used = newline.map_or(buf.len(), |at| at + 1);
        reader.consume(used);
        if newline.is_some() {
            return Ok(Some(fits));
        }
    }
}
