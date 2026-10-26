//! Apps holding a camera open themselves (V4L2, as Chrome does without the
//! camera portal), which PipeWire never sees: inotify on the video device
//! nodes wakes one thread on each open and close, and only then is `/proc`
//! scanned for the holders. Nothing runs between events. The `camera`
//! request answers the last list, for an island view that loads late.
//! PROTOCOL.md, "Camera".

mod holders;
mod latest;
pub(crate) mod watch;

use std::path::{Path, PathBuf};
use std::sync::Arc;

use latest::Latest;
use serde_json::json;

use crate::proto::{self, Req};
use crate::sandbox;

/// Where the video nodes live; `ISLA_SYSTEM_VIDEO_DIR` points elsewhere
/// (the sandbox's stand-in devices).
const DEFAULT_DIR: &str = "/dev";

/// The holders last announced, shared with the request handler.
pub struct Camera {
    last: Arc<Latest>,
}

/// Watches the cameras for the life of the process. Inside a sandbox only
/// a directory of its own is watched, never the machine's devices; then,
/// as without a directory, the list stays empty.
pub fn start() -> Camera {
    let last = Arc::new(Latest::default());
    let camera = Camera { last: Arc::clone(&last) };
    let dir = std::env::var("ISLA_SYSTEM_VIDEO_DIR").unwrap_or_else(|_| DEFAULT_DIR.into());
    let dir = match std::fs::canonicalize(&dir) {
        Ok(dir) => dir,
        Err(error) => {
            eprintln!("isla-system: camera directory {dir}: {error}");
            return camera;
        }
    };
    if !sandbox::path_allowed(&dir) {
        eprintln!("isla-system: in a sandbox, cameras only under its own directory");
        return camera;
    }
    std::thread::spawn(move || {
        if let Err(error) = run(&dir, &last) {
            eprintln!("isla-system: watching cameras: {error}");
        }
    });
    camera
}

impl Camera {
    /// `{"cmd": "camera"}`: `{"holders": [...]}`, the last list, sent
    /// under the list's lock so no newer event can go out before it.
    pub fn handle(&self, req: Req) -> Result<(), Req> {
        if req.cmd != "camera" {
            return Err(req);
        }
        self.last.answer(|holders| req.ok(json!({ "holders": holders })));
        Ok(())
    }
}

/// Announces the holders at start, then after every burst of events that
/// changed them. Isla's own processes (the island and what it started,
/// QtWebEngine's included) are the helper's parent and its descendants.
fn run(dir: &Path, last: &Latest) -> std::io::Result<()> {
    let mut watch = watch::Watch::new(dir)?;
    let me = holders::Me { pid: std::process::id(), island: std::os::unix::process::parent_id() };
    loop {
        let devices: Vec<PathBuf> = watch.devices();
        let now = holders::scan(Path::new("/proc"), &devices, &me);
        last.publish(now, |holders| proto::event("camera", json!({ "holders": holders })));
        watch.wait()?;
    }
}
