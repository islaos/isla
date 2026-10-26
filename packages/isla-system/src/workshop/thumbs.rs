//! The Workshop's previews on the shared queue and cache: `<id>.part`
//! fetched from the search's preview URL, checked (status, type, size,
//! magic, at most 2048x2048), renamed to `<id>.<ext>`.

use std::path::{Path, PathBuf};
use std::sync::Mutex;

use super::{Shared, image, net, reject};
use crate::proto::Req;
use crate::web::curl::{Fail, Reply, fail, read_capped};
use crate::web::thumbs::{Queue, Source};

pub const EXTS: [&str; 4] = ["jpg", "png", "gif", "webp"];
const MAX_SIDE: u32 = 2048;

/// The checks of a preview in `part`: the extension on success.
fn check(reply: &Reply, part: &Path) -> Result<&'static str, Fail> {
    net::status(reply)?;
    if !matches!(reply.content_type.as_str(), "image/jpeg" | "image/png" | "image/gif" | "image/webp") {
        return Err(fail("notImage", format!("content type {}", reply.content_type)));
    }
    let body = read_capped(part, net::CAP)?;
    let ext = image::magic(&body).ok_or_else(|| fail("notImage", "not a JPEG, PNG, GIF or WEBP"))?;
    match image::dimensions(&body) {
        Some((w, h)) if w <= MAX_SIDE && h <= MAX_SIDE => Ok(ext),
        Some((w, h)) => Err(fail("tooLarge", format!("{w}x{h}"))),
        None => Err(fail("notImage", "no dimensions in the header")),
    }
}

impl Source for Shared {
    fn queue(&self) -> &Mutex<Queue> {
        &self.thumbs
    }

    fn cache(&self) -> Option<&Path> {
        self.cache.as_deref()
    }

    fn fetch(&self, id: &str) -> Result<PathBuf, Fail> {
        let url = self.preview(id)?;
        let dir = self.cache_dir()?;
        let part = dir.join(format!("{id}.part"));
        let checked =
            net::get(&self.net, &url, &part).and_then(|reply| check(&reply, &part)).and_then(|ext| {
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
