//! `gamesWatch`: while the island shows the Games page, the running games
//! every 2 s, a `gamesRunning` event at once and on every change. Outside
//! a sandbox from /proc; inside one only from the `ISLA_GAMES_RUNNING`
//! fixture under it, never the machine's processes. Nothing runs while
//! off; stopping never waits for the thread.

use std::collections::HashMap;
use std::io::Read;
use std::os::fd::{AsRawFd, OwnedFd};
use std::path::{Path, PathBuf};

use serde_json::{Value, json};

use super::library::{self, App};
use super::running::{self, Game};
use crate::proto::{self, Req};
use crate::workshop::watch::pipe;

const PERIOD_MS: i32 = 2000;
/// A fixture above this is not one.
const MAX_FIXTURE: u64 = 64 * 1024;

/// Where the running games come from.
#[derive(Clone, Debug)]
pub enum Source {
    /// A /proc tree and the Steam root the names come from.
    Proc { proc: PathBuf, root: Option<PathBuf> },
    /// A sandbox's JSON file holding the event's `games`.
    Fixture(PathBuf),
}

/// The running watch: its stop pipe's write end. Its thread is detached.
pub struct Watcher {
    stop: OwnedFd,
}

impl Watcher {
    /// Starts the thread, which answers `req` (`watching: true`) before
    /// its first event; None (and `req` failed) when it cannot.
    pub fn start(source: Source, req: Req) -> Option<Watcher> {
        let (read, write) = match pipe() {
            Ok(ends) => ends,
            Err(error) => {
                eprintln!("isla-system: games watch: {error}");
                req.fail("failed", &error.to_string());
                return None;
            }
        };
        std::thread::spawn(move || {
            req.ok(json!({ "watching": true }));
            run(&source, &read);
        });
        Some(Watcher { stop: write })
    }

    /// Tells the thread to end at its next wait; it sends nothing after.
    pub fn stop(self) {
        // SAFETY: one byte from a valid buffer to an owned pipe.
        let _ = unsafe { libc::write(self.stop.as_raw_fd(), b"x".as_ptr().cast(), 1) };
    }
}

/// Waits up to `ms` for the stop byte; true when it came.
fn stopped(stop: &OwnedFd, ms: i32) -> bool {
    let mut pfd = libc::pollfd { fd: stop.as_raw_fd(), events: libc::POLLIN, revents: 0 };
    // SAFETY: one valid pollfd.
    unsafe { libc::poll(&raw mut pfd, 1, ms) > 0 }
}

fn run(source: &Source, stop: &OwnedFd) {
    let mut apps = Apps::default();
    let mut last: Option<Vec<Value>> = None;
    loop {
        let games = match source {
            Source::Proc { proc, root } => {
                let mut lookup = |appid: &str| apps.get(root.as_deref(), appid);
                running::scan(proc, &mut lookup).iter().map(Game::to_json).collect()
            }
            Source::Fixture(path) => fixture(path),
        };
        if stopped(stop, 0) {
            return;
        }
        if last.as_ref() != Some(&games) {
            proto::event("gamesRunning", json!({ "games": games }));
            last = Some(games);
        }
        if stopped(stop, PERIOD_MS) {
            return;
        }
    }
}

/// The appmanifests' games by appid, read again only when a reaper names
/// an appid not seen yet.
#[derive(Default)]
struct Apps {
    known: HashMap<String, Option<App>>,
}

impl Apps {
    fn get(&mut self, root: Option<&Path>, appid: &str) -> Option<App> {
        if !self.known.contains_key(appid) {
            let all = library::apps(root).unwrap_or_default();
            self.known = all.into_iter().map(|app| (app.appid.clone(), Some(app))).collect();
            self.known.entry(appid.to_string()).or_insert(None);
        }
        self.known.get(appid).cloned().flatten()
    }
}

/// The fixture's games, each with exactly the event's fields; [] when it
/// is missing or not a list (an entry with a wrong field is dropped).
pub fn fixture(path: &Path) -> Vec<Value> {
    let mut text = Vec::new();
    let read = std::fs::File::open(path).and_then(|file| file.take(MAX_FIXTURE).read_to_end(&mut text));
    let list = read.ok().and_then(|_| serde_json::from_slice::<Value>(&text).ok());
    let Some(Value::Array(list)) = list else { return Vec::new() };
    let game = |item: &Value| {
        Some(json!({
            "appid": item.get("appid")?.as_str()?, "name": item.get("name")?.as_str()?,
            "exe": item.get("exe")?.as_str()?, "wine": item.get("wine")?.as_bool()?,
            "pid": item.get("pid")?.as_u64()?, "mangohud": item.get("mangohud")?.as_bool()?,
        }))
    };
    list.iter().filter_map(game).collect()
}
