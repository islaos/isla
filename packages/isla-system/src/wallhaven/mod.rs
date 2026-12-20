//! Wallhaven: searches through its API, thumbnails into a cache, full
//! wallpapers into a folder, and the API key in the keyring, all through
//! curl. PROTOCOL.md, "Wallhaven".

mod download;
mod fetch;
mod handle;
mod key;
mod params;
mod search;
mod thumbs;
mod url;

use std::collections::HashSet;
use std::path::{Path, PathBuf};
use std::sync::atomic::AtomicU64;
use std::sync::{Arc, Mutex};

use crate::proto::Req;
use crate::sandbox::{self, Net};
use crate::web::ids::Ids;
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
    ids: Mutex<Ids<Urls>>,
    /// Wallpapers being downloaded now.
    downloads: Mutex<HashSet<String>>,
    thumbs: Mutex<crate::web::thumbs::Queue>,
    /// Names the searches' body files apart.
    searches: AtomicU64,
}

pub struct Wallhaven {
    shared: Arc<Shared>,
}

/// Resolves the fence, the secret-tool and the cache directory once;
/// nothing runs until a request.
pub fn start() -> Wallhaven {
    let shared = Shared {
        net: sandbox::fake_socket("ISLA_WALLHAVEN_SOCKET"),
        tool: sandbox::secret_tool(),
        cache: crate::web::cache_home("wallhaven"),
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
        crate::web::private_dir(self.cache.as_deref())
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
