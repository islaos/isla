//! Opening commands: apps, the clipboard, mounts, bookmarks and the shelf.

use serde_json::json;

use super::args::{path_arg, paths_arg};
use super::{clip, openwith, places, shelf};
use crate::proto::{Handled, Req};

/// Opening: apps, the clipboard, mounting drives and bookmarking folders.
pub(super) fn open(req: Req) -> Handled {
    match req.cmd.as_str() {
        "apps" => req.spawn(|r| Ok(openwith::apps_for(&path_arg(r, "path")?))),
        "open" => req.spawn(|r| {
            openwith::open(&paths_arg(r, "paths")?, r.opt_str("app").as_deref())?;
            Ok(json!({}))
        }),
        "clipboard" => {
            // `cut` is the island's business (it moves on paste); other
            // apps get the same file list either way.
            let result =
                paths_arg(&req, "paths").and_then(|paths| clip::copy_paths(&paths)).map(|_| json!({}));
            req.finish(result);
        }
        "copyText" => {
            let result = req.str("text").and_then(clip::copy_text).map(|_| json!({}));
            req.finish(result);
        }
        "mount" => req.spawn(|r| Ok(json!({ "path": places::mount(&r.str("device")?)? }))),
        "unmount" => req.spawn(|r| {
            places::unmount(&r.str("device")?, r.bool("eject", false))?;
            Ok(json!({}))
        }),
        "addBookmark" => req.spawn(|r| {
            places::add_bookmark(&path_arg(r, "path")?)?;
            Ok(json!({}))
        }),
        "removeBookmark" => req.spawn(|r| {
            places::remove_bookmark(&path_arg(r, "path")?)?;
            Ok(json!({}))
        }),
        _ => return Err(req),
    }
    Ok(())
}

/// The shelf: listing, adding, removing and clearing its items.
pub(super) fn shelf_cmd(req: Req) -> Handled {
    match req.cmd.as_str() {
        "shelf" => req.ok(shelf::current()),
        "shelfAdd" => {
            let now = chrono::Utc::now().timestamp();
            let result =
                req.strs("paths").and_then(|paths| shelf::change(|items| shelf::add(items, &paths, now)));
            req.finish(result);
        }
        "shelfRemove" => {
            let result =
                req.strs("paths").and_then(|paths| shelf::change(|items| shelf::remove(items, &paths)));
            req.finish(result);
        }
        "shelfClear" => req.finish(shelf::change(Vec::clear)),
        _ => return Err(req),
    }
    Ok(())
}
