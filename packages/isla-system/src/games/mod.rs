//! Settings > Games: one frame rate limit for every Steam game, per game
//! exceptions and MangoHud's in-game overlay, written as MangoHud's config
//! files; the games Steam installed; the games running now. PROTOCOL.md,
//! "Games".

mod apply;
mod exes;
mod library;
mod render;
mod running;
mod settings;
mod watch;
mod wine;

#[cfg(test)]
mod tests;

use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};

use serde_json::json;

use crate::proto::Req;
use crate::sandbox;
use settings::Settings;
use watch::Source;

pub struct Games {
    /// `$XDG_CONFIG_HOME` (else `~/.config`), None when unknown or outside
    /// the sandbox when in one.
    config: Option<PathBuf>,
    /// The Steam root, None in a sandbox without its own.
    root: Option<PathBuf>,
    /// Where the running games come from, None in a sandbox without a
    /// fixture.
    running: Option<Source>,
    /// One `gamesSet` writes at a time, in the order they came.
    writing: Arc<Mutex<()>>,
    watcher: Mutex<Option<watch::Watcher>>,
}

/// The config home MangoHud reads too: `$XDG_CONFIG_HOME`, else
/// `$HOME/.config`; inside a sandbox only one under it.
fn config_home() -> Option<PathBuf> {
    std::env::var("XDG_CONFIG_HOME")
        .ok()
        .map(PathBuf::from)
        .filter(|dir| dir.is_absolute())
        .or_else(|| {
            let home = std::env::var("HOME").ok().filter(|home| home.starts_with('/'))?;
            Some(Path::new(&home).join(".config"))
        })
        .filter(|dir| sandbox::path_allowed(dir))
}

/// /proc outside a sandbox; inside one only an `ISLA_GAMES_RUNNING` file
/// under it.
fn running_source(root: Option<PathBuf>) -> Option<Source> {
    if !sandbox::owned() {
        return Some(Source::Proc { proc: PathBuf::from("/proc"), root });
    }
    let path = std::env::var("ISLA_GAMES_RUNNING").ok().filter(|path| path.starts_with('/'))?;
    sandbox::path_allowed(Path::new(&path)).then(|| Source::Fixture(path.into()))
}

/// Resolves the fences once; nothing runs until a request.
pub fn start() -> Games {
    let root = sandbox::steam_root();
    Games {
        config: config_home(),
        running: running_source(root.clone()),
        root,
        writing: Arc::default(),
        watcher: Mutex::default(),
    }
}

impl Games {
    /// Handles the `games*` commands; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        match req.cmd.as_str() {
            "gamesSettings" => match self.config.clone() {
                Some(config) => {
                    std::thread::spawn(move || req.ok(json!({ "settings": apply::load(&config).to_json() })));
                }
                None => req.fail("failed", "no config directory"),
            },
            "gamesSet" => self.set(req),
            "gamesLibrary" => {
                let root = self.root.clone();
                std::thread::spawn(move || req.ok(library::list(root.as_deref())));
            }
            "gamesWatch" => self.watch(req),
            _ => return Err(req),
        }
        Ok(())
    }

    /// Validates at once, then persists and renders on its own thread.
    fn set(&self, req: Req) {
        let parsed =
            req.get("settings").ok_or_else(|| "settings: missing".to_string()).and_then(Settings::parse);
        let settings = match parsed {
            Ok(settings) => settings,
            Err(message) => return req.fail("invalid", &message),
        };
        let Some(config) = self.config.clone() else { return req.fail("failed", "no config directory") };
        let writing = self.writing.clone();
        std::thread::spawn(move || {
            let _turn = writing.lock().unwrap_or_else(|e| e.into_inner());
            match apply::apply(&config, &settings) {
                Ok(done) => req.ok(json!({
                    "settings": settings.to_json(), "files": done.files,
                    "removed": done.removed, "backedUp": done.backed_up,
                })),
                Err(error) => {
                    eprintln!("isla-system: games set: {error}");
                    req.fail("failed", &error.to_string());
                }
            }
        });
    }

    /// `on` true starts the running watch (again), false stops it; with
    /// nowhere to look (a sandbox without its fixture) `watching: false`.
    fn watch(&self, req: Req) {
        let Some(on) = req.bool("on") else { return req.fail("invalid", "on: not a boolean") };
        let mut slot = self.watcher.lock().unwrap_or_else(|e| e.into_inner());
        if let Some(old) = slot.take() {
            old.stop();
        }
        match self.running.clone().filter(|_| on) {
            Some(source) => *slot = watch::Watcher::start(source, req),
            None => req.ok(json!({ "watching": false })),
        }
    }
}
