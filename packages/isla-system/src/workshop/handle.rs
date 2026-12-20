//! The `workshop*` commands: the dispatch and each command's handler.

use serde_json::json;

use super::{KEYRING, Workshop, library, params, reject, search, text, thumbs, valid_key, watch};
use crate::proto::Req;
use crate::web::curl::fail;
use crate::web::thumbs as queue;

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
