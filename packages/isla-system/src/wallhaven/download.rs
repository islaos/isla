//! `wallhavenDownload`: a full wallpaper into the user's folder through a
//! hidden `.part` file, one download per wallpaper at a time.

use std::path::{Path, PathBuf};
use std::sync::Arc;

use serde_json::json;

use super::fetch::{self, FULL_CAP, Fail, Kind, fail};
use super::{Shared, reject, wallpaper};
use crate::proto::Req;

/// `dir` is absolute with no `..` part, and inside a sandbox under the
/// sandbox's directory (the sandbox shares `$HOME`, so a test never
/// writes the user's own wallpaper folder).
fn valid_dir(dir: &str) -> bool {
    dir.starts_with('/')
        && !dir.split('/').any(|part| part == "..")
        && crate::sandbox::path_allowed(Path::new(dir))
}

/// Checks the arguments, then downloads on its own thread.
pub fn start(shared: &Arc<Shared>, req: Req) {
    let Some(id) = wallpaper(&req) else { return req.fail("invalid", "bad wallpaper id") };
    let Some(dir) = req.str("dir").filter(|dir| valid_dir(dir)).map(PathBuf::from) else {
        return req
            .fail("invalid", "dir must be an absolute path without .., inside the sandbox when in one");
    };
    let url = match shared.urls(&id, true) {
        Ok(url) => url,
        Err(error) => return req.fail(error.code, &error.message),
    };
    if !shared.downloads.lock().unwrap_or_else(|e| e.into_inner()).insert(id.clone()) {
        return req.fail("busy", "already downloading this wallpaper");
    }
    let shared = shared.clone();
    std::thread::spawn(move || {
        let done = download(&shared, &id, &dir, &url);
        shared.downloads.lock().unwrap_or_else(|e| e.into_inner()).remove(&id);
        match done {
            Ok((path, existed)) => req.ok(json!({ "path": path, "existed": existed })),
            Err(error) => reject(req, "download", &error),
        }
    });
}

/// The wallpaper's path and whether it was there already.
fn download(shared: &Shared, id: &str, dir: &Path, url: &str) -> Result<(PathBuf, bool), Fail> {
    std::fs::create_dir_all(dir).map_err(|error| fail("failed", format!("{}: {error}", dir.display())))?;
    let found = ["jpg", "png", "webp"]
        .iter()
        .map(|ext| dir.join(format!("wallhaven-{id}.{ext}")))
        .find(|p| p.exists());
    if let Some(path) = found {
        return Ok((path, true));
    }
    shared.online()?;
    let part = dir.join(format!(".wallhaven-{id}.part"));
    let checked = fetch::run(&shared.net, Kind::Full, url, &part, None)
        .and_then(|reply| fetch::image(&reply, &part, FULL_CAP))
        .and_then(|ext| {
            let path = dir.join(format!("wallhaven-{id}.{ext}"));
            std::fs::rename(&part, &path).map(|()| path).map_err(|error| fail("failed", error.to_string()))
        });
    if checked.is_err() {
        let _ = std::fs::remove_file(&part);
    }
    checked.map(|path| (path, false))
}
