//! Wallpaper Engine's Steam Workshop: searches through the Steam Web API
//! with the user's key (in the keyring), previews into a cache, and the
//! items Steam already downloaded. PROTOCOL.md, "Workshop".

mod handle;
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

use crate::proto::Req;
use crate::sandbox::{self, Net};
use crate::web::curl::{Fail, fail};
use crate::web::ids::Ids;
use crate::web::keyring::Keyring;
use crate::web::thumbs::Queue;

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
