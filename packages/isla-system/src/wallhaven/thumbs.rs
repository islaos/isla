//! Wallhaven's thumbnails on the shared queue and cache: `<id>.part`
//! fetched from the search's URL, checked, renamed to `<id>.<ext>`.

use std::path::{Path, PathBuf};
use std::sync::Mutex;

use super::fetch::{self, Fail, Kind, fail};
use super::{Shared, reject};
use crate::proto::Req;
use crate::web::thumbs::{Queue, Source};

pub use crate::web::thumbs::{cancel, evict, request};

const EXTS: [&str; 3] = ["jpg", "png", "webp"];
/// The thumb's cap, as curl's `--max-filesize`.
const THUMB_CAP: u64 = 2 * 1024 * 1024;

/// The cached thumb of `id` (any extension), its mtime bumped.
pub fn hit(dir: &Path, id: &str) -> Option<PathBuf> {
    crate::web::thumbs::hit(dir, id, &EXTS)
}

impl Source for Shared {
    fn queue(&self) -> &Mutex<Queue> {
        &self.thumbs
    }

    fn cache(&self) -> Option<&Path> {
        self.cache.as_deref()
    }

    /// Downloads `<id>.part`, checks it, renames it to `<id>.<ext>`.
    fn fetch(&self, id: &str) -> Result<PathBuf, Fail> {
        let url = self.urls(id, false)?;
        let dir = self.cache_dir()?;
        let part = dir.join(format!("{id}.part"));
        let checked = fetch::run(&self.net, Kind::Thumb, &url, &part, None)
            .and_then(|reply| fetch::image(&reply, &part, THUMB_CAP))
            .and_then(|ext| {
                let path = dir.join(format!("{id}.{ext}"));
                std::fs::rename(&part, &path)
                    .map(|()| path)
                    .map_err(|error| fail("failed", error.to_string()))
            });
        if checked.is_err() {
            let _ = std::fs::remove_file(&part);
        }
        checked
    }

    fn reject(&self, req: Req, error: &Fail) {
        reject(req, "thumb", error);
    }
}
