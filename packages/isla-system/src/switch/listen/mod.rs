//! The switch socket: binding it, accepting at most 8 writers at once
//! (a new one evicts the oldest that has not said anything yet), and each
//! connection's reader, which only parses and updates the run.

mod apply;
mod line;
mod slots;

use std::collections::HashMap;
use std::fs::{self, DirBuilder, Permissions};
use std::io::{self, BufReader, ErrorKind};
use std::os::unix::fs::{DirBuilderExt, PermissionsExt};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::Path;
use std::sync::Arc;
use std::time::{Duration, Instant};

pub use apply::apply;
pub use line::read_line;
#[cfg(test)]
pub use slots::Slots;
use slots::{SharedSlots, lock};

use super::Shared;
use super::nix::{self, Line};

/// A longer line is skipped whole.
const MAX_LINE: usize = 64 << 10;
/// A connection that has not sent a nix line or a marker yet is dropped
/// after this. Long enough for nix's first line after evaluating a whole
/// system; until then it is also the first evicted when the slots are full.
const FIRST_LINE: Duration = Duration::from_secs(15 * 60);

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
