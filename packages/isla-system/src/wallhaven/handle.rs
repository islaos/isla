//! The `wallhaven*` commands: the dispatch and each command's handler.

use serde_json::json;

use super::fetch::fail;
use super::{Wallhaven, download, key, params, reject, search, thumbs, wallpaper};
use crate::proto::Req;

impl Wallhaven {
    /// Handles the `wallhaven*` commands; anything else comes back.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        match req.cmd.as_str() {
            "wallhavenSearch" => self.search(req),
            "wallhavenThumb" => self.thumb(req),
            "wallhavenCancel" => {
                let only = req.str("wallpaper").map(str::to_string);
                thumbs::cancel(self.shared.as_ref(), only.as_deref());
                req.ok(json!({}));
            }
            "wallhavenDownload" => download::start(&self.shared, req),
            "wallhavenKey" => self.key(req),
            "wallhavenKeyring" => {
                let tool = self.shared.tool.clone();
                std::thread::spawn(move || match key::KEYRING.probe(&tool) {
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
            let done =
                if key.is_empty() { key::KEYRING.clear(&tool) } else { key::KEYRING.store(&tool, &key) };
            match done {
                Ok(()) => req.ok(json!({ "stored": !key.is_empty() })),
                Err(message) => reject(req, "key", &fail("keyring", message)),
            }
        });
    }
}
