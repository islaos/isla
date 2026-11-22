//! Wallpaper Engine's Steam Workshop: searches through the Steam Web API
//! with the user's key (in the keyring), previews into a cache, and the
//! items Steam already downloaded. PROTOCOL.md, "Workshop".

mod image;
pub(crate) mod library;
mod net;
mod params;
mod search;
mod text;
mod thumbs;
mod url;
pub(crate) mod watch;

use std::path::{Path, PathBuf};
use std::sync::atomic::AtomicU64;
use std::sync::{Arc, Mutex};

use serde_json::json;

use crate::proto::Req;
use crate::sandbox::{self, Net};
use crate::web::curl::{Fail, fail};
use crate::web::ids::Ids;
use crate::web::keyring::Keyring;
use crate::web::thumbs::{self as queue, Queue};

const KEYRING: Keyring =
    Keyring { service: "isla-steam", label: "Isla: Steam Web API key", valid: valid_key };

/// A Steam Web API key: 32 hexadecimal digits.
fn valid_key(key: &str) -> bool {
    key.len() == 32 && key.bytes().all(|b| b.is_ascii_hexdigit())
}

/// What the request threads share.
pub struct Shared {
    net: Net,
    tool: String,
    /// The preview cache, None without XDG_CACHE_HOME or HOME.
    cache: Option<PathBuf>,
    /// The Steam root, None in a sandbox without its own.
    root: Option<PathBuf>,
    /// id -> preview URL from this process's searches.
    previews: Mutex<Ids<String>>,
    thumbs: Mutex<Queue>,
    /// Names the searches' body files apart.
    searches: AtomicU64,
}

pub struct Workshop {
    shared: Arc<Shared>,
    /// The library watch while the island shows the Workshop.
    watcher: Mutex<Option<watch::Watcher>>,
}

/// Resolves the fences, the secret-tool and the cache directory once;
/// nothing runs until a request.
pub fn start() -> Workshop {
    let shared = Shared {
        net: sandbox::fake_socket("ISLA_STEAM_SOCKET"),
        tool: sandbox::secret_tool(),
        cache: crate::web::cache_home("workshop"),
        root: sandbox::steam_root(),
        previews: Mutex::default(),
        thumbs: Mutex::default(),
        searches: AtomicU64::new(0),
    };
    Workshop { shared: Arc::new(shared), watcher: Mutex::default() }
}

impl Shared {
    fn cache_dir(&self) -> Result<&Path, Fail> {
        crate::web::private_dir(self.cache.as_deref())
    }

    /// `offline` when fenced off the network.
    fn online(&self) -> Result<(), Fail> {
        if self.net == Net::Off { Err(fail("offline", "no Steam in this sandbox")) } else { Ok(()) }
    }

    /// The preview URL a search gave an item, else `unknownId`.
    fn preview(&self, id: &str) -> Result<String, Fail> {
        let previews = self.previews.lock().unwrap_or_else(|e| e.into_inner());
        previews.get(id).cloned().ok_or_else(|| fail("unknownId", "no preview from a search"))
    }
}

/// Sends a failure, logging its code and message (never the key or a URL).
fn reject(req: Req, what: &str, error: &Fail) {
    eprintln!("isla-system: workshop {what}: {} {}", error.code, error.message);
    req.fail(error.code, &error.message);
}

impl Workshop {
    /// Handles the `workshop*` commands; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        match req.cmd.as_str() {
            "workshopSearch" => self.search(req),
            "workshopThumb" => self.thumb(req),
            "workshopCancel" => {
                let only = req.str("item").map(str::to_string);
                queue::cancel(self.shared.as_ref(), only.as_deref());
                req.ok(json!({}));
            }
            "workshopKey" => self.key(req),
            "workshopKeyring" => {
                let tool = self.shared.tool.clone();
                std::thread::spawn(move || match KEYRING.probe(&tool) {
                    Ok(keyed) => req.ok(json!({ "keyring": true, "keyed": keyed })),
                    Err(_) => req.ok(json!({ "keyring": false, "keyed": false })),
                });
            }
            "workshopWatch" => self.watch(req),
            "workshopLibrary" => {
                let root = self.shared.root.clone();
                std::thread::spawn(move || req.ok(library::list(root.as_deref())));
            }
            _ => return Err(req),
        }
        Ok(())
    }

    fn search(&self, req: Req) {
        let search = match params::parse(&req) {
            Ok(search) => search,
            Err(message) => return req.fail("invalid", &message),
        };
        if let Err(error) = self.shared.online() {
            return req.fail(error.code, &error.message);
        }
        let shared = self.shared.clone();
        std::thread::spawn(move || search::run(&shared, &search, req));
    }

    /// `on` true starts the library watch (again, with the set as it is
    /// now), false stops it; without a Steam root there is nothing to
    /// watch and it answers `watching: false`.
    fn watch(&self, req: Req) {
        let Some(on) = req.bool("on") else { return req.fail("invalid", "on is not a boolean") };
        let mut slot = self.watcher.lock().unwrap_or_else(|e| e.into_inner());
        if let Some(old) = slot.take() {
            old.stop();
        }
        let root = self.shared.root.clone().filter(|_| on);
        match root.map(watch::Watcher::start).transpose() {
            Ok(watcher) => {
                let watching = watcher.is_some();
                *slot = watcher;
                req.ok(json!({ "watching": watching }));
            }
            Err(error) => reject(req, "watch", &fail("failed", error.to_string())),
        }
    }

    /// A cache hit at once; else queued for the workers.
    fn thumb(&self, req: Req) {
        let Some(id) = req.str("item").filter(|id| text::valid_id(id)).map(str::to_string) else {
            return req.fail("invalid", "bad item id");
        };
        if let Some(path) = self.shared.cache.as_deref().and_then(|dir| queue::hit(dir, &id, &thumbs::EXTS)) {
            return req.ok(json!({ "path": path }));
        }
        match self.shared.preview(&id).and_then(|_| self.shared.online()) {
            Ok(()) => queue::request(&self.shared, id, req),
            Err(error) => req.fail(error.code, &error.message),
        }
    }

    /// Stores (or with "" clears) the key, on its own thread.
    fn key(&self, req: Req) {
        let Some(key) = req.str("key").map(str::to_string) else {
            return req.fail("invalid", "key is not a string");
        };
        if !key.is_empty() && !valid_key(&key) {
            return req.fail("invalid", "the key is 32 hexadecimal digits");
        }
        let tool = self.shared.tool.clone();
        std::thread::spawn(move || {
            let done = if key.is_empty() { KEYRING.clear(&tool) } else { KEYRING.store(&tool, &key) };
            match done {
                Ok(()) => req.ok(json!({ "stored": !key.is_empty() })),
                Err(message) => reject(req, "key", &fail("keyring", message)),
            }
        });
    }
}

#[cfg(test)]
mod tests {
    use super::valid_key;

    #[test]
    fn keys_are_32_hex_digits() {
        assert!(valid_key("0123456789ABCDEF0123456789ABCDEF"));
        assert!(valid_key("0123456789abcdef0123456789abcdef"));
        assert!(!valid_key("0123456789ABCDEF0123456789ABCDE"));
        assert!(!valid_key("0123456789ABCDEF0123456789ABCDEG"));
        assert!(!valid_key("0123456789ABCDEF0123456789ABCDE\""));
    }
}
