//! Wallhaven: searches through its API, thumbnails into a cache, full
//! wallpapers into a folder, and the API key in the keyring, all through
//! curl. PROTOCOL.md, "Wallhaven".

mod download;
mod fetch;
mod ids;
mod key;
mod params;
mod search;
mod thumbs;
mod url;

use std::collections::HashSet;
use std::os::unix::fs::{DirBuilderExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::sync::atomic::AtomicU64;
use std::sync::{Arc, Mutex};

use serde_json::json;

use crate::proto::Req;
use crate::sandbox::{self, Net};
use fetch::{Fail, fail};

/// The two URLs a search gave a wallpaper.
pub struct Urls {
    pub thumb: String,
    pub full: String,
}

/// What the request threads share.
pub struct Shared {
    net: Net,
    tool: String,
    /// The thumb cache, None without XDG_CACHE_HOME or HOME.
    cache: Option<PathBuf>,
    /// id -> URLs from this process's searches.
    ids: Mutex<ids::Ids>,
    /// Wallpapers being downloaded now.
    downloads: Mutex<HashSet<String>>,
    thumbs: Mutex<thumbs::Queue>,
    /// Names the searches' body files apart.
    searches: AtomicU64,
}

pub struct Wallhaven {
    shared: Arc<Shared>,
}

/// Resolves the fence, the secret-tool and the cache directory once;
/// nothing runs until a request.
pub fn start() -> Wallhaven {
    let cache = std::env::var("XDG_CACHE_HOME")
        .ok()
        .map(PathBuf::from)
        .filter(|dir| dir.is_absolute())
        .or_else(|| {
            std::env::var("HOME")
                .ok()
                .filter(|home| home.starts_with('/'))
                .map(|home| Path::new(&home).join(".cache"))
        })
        .map(|dir| dir.join("isla/wallhaven"))
        // Inside a sandbox (which shares $HOME) only a cache under it.
        .filter(|dir| sandbox::path_allowed(dir));
    let shared = Shared {
        net: sandbox::fake_socket("ISLA_WALLHAVEN_SOCKET"),
        tool: sandbox::secret_tool(),
        cache,
        ids: Mutex::default(),
        downloads: Mutex::default(),
        thumbs: Mutex::default(),
        searches: AtomicU64::new(0),
    };
    Wallhaven { shared: Arc::new(shared) }
}

impl Shared {
    /// The cache directory, created mode 0700.
    fn cache_dir(&self) -> Result<&Path, Fail> {
        let dir = self.cache.as_deref().ok_or_else(|| fail("failed", "no cache directory"))?;
        let made = std::fs::DirBuilder::new().recursive(true).mode(0o700).create(dir);
        made.and_then(|()| std::fs::set_permissions(dir, std::fs::Permissions::from_mode(0o700)))
            .map_err(|error| fail("failed", format!("cache directory: {error}")))?;
        Ok(dir)
    }

    /// `offline` when fenced off the network.
    fn online(&self) -> Result<(), Fail> {
        if self.net == Net::Off { Err(fail("offline", "no Wallhaven in this sandbox")) } else { Ok(()) }
    }

    /// The URLs of a wallpaper a search gave, else `unknownId`.
    fn urls(&self, id: &str, full: bool) -> Result<String, Fail> {
        let ids = self.ids.lock().unwrap_or_else(|e| e.into_inner());
        let urls = ids.get(id).ok_or_else(|| fail("unknownId", "not from a search"))?;
        Ok(if full { urls.full.clone() } else { urls.thumb.clone() })
    }
}

/// Sends a failure, logging its code and message (never the key).
fn reject(req: Req, what: &str, error: &Fail) {
    eprintln!("isla-system: wallhaven {what}: {} {}", error.code, error.message);
    req.fail(error.code, &error.message);
}

/// The `wallpaper` argument, a valid id.
fn wallpaper(req: &Req) -> Option<String> {
    req.str("wallpaper").filter(|id| url::valid_id(id)).map(str::to_string)
}

impl Wallhaven {
    /// Handles the `wallhaven*` commands; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        match req.cmd.as_str() {
            "wallhavenSearch" => self.search(req),
            "wallhavenThumb" => self.thumb(req),
            "wallhavenCancel" => {
                let only = req.str("wallpaper").map(str::to_string);
                thumbs::cancel(&self.shared, only.as_deref());
                req.ok(json!({}));
            }
            "wallhavenDownload" => download::start(&self.shared, req),
            "wallhavenKey" => self.key(req),
            "wallhavenKeyring" => {
                let tool = self.shared.tool.clone();
                std::thread::spawn(move || match key::probe(&tool) {
                    Ok(keyed) => req.ok(json!({ "keyring": true, "keyed": keyed })),
                    Err(_) => req.ok(json!({ "keyring": false, "keyed": false })),
                });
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

    /// A cache hit at once; else queued for the workers.
    fn thumb(&self, req: Req) {
        let Some(id) = wallpaper(&req) else { return req.fail("invalid", "bad wallpaper id") };
        if let Some(path) = self.shared.cache.as_deref().and_then(|dir| thumbs::hit(dir, &id)) {
            return req.ok(json!({ "path": path }));
        }
        let checked = self.shared.urls(&id, false).and_then(|_| self.shared.online());
        match checked {
            Ok(()) => thumbs::request(&self.shared, id, req),
            Err(error) => req.fail(error.code, &error.message),
        }
    }

    /// Stores (or with "" clears) the key, on its own thread.
    fn key(&self, req: Req) {
        let Some(key) = req.str("key").map(str::to_string) else {
            return req.fail("invalid", "key is not a string");
        };
        if !key.is_empty() && !key::valid(&key) {
            return req.fail("invalid", "the key is 8 to 128 letters and digits");
        }
        let tool = self.shared.tool.clone();
        std::thread::spawn(move || {
            let done = if key.is_empty() { key::clear(&tool) } else { key::store(&tool, &key) };
            match done {
                Ok(()) => req.ok(json!({ "stored": !key.is_empty() })),
                Err(message) => reject(req, "key", &fail("keyring", message)),
            }
        });
    }
}
