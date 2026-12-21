//! Freedesktop thumbnails ($XDG_CACHE_HOME/thumbnails). PROTOCOL.md,
//! "Thumbnails".
//!
//! Requests land in one queue drained by a few low priority workers, so a
//! folder of photos never starves the rest of the core. Each thumbnail is
//! written the way the spec asks (PNG with `Thumb::URI` and `Thumb::MTime`,
//! temp file plus rename, 0700 dirs, 0600 files), so Nautilus and Isla
//! share the cache.
//!
//! Layout: `cache` names and validates cached files, `queue` runs the
//! workers, `generate` makes one thumbnail, `render` picks the thumbnailer,
//! `image_job` decodes images in the sandbox, `tools` drives ffmpeg and
//! pdftoppm, `sandbox` runs them confined,
//! `write` encodes and stores PNGs.

mod cache;
mod generate;
mod image_job;
mod queue;
mod render;
mod sandbox;
mod tools;
mod write;

#[cfg(test)]
mod tests;

use std::path::PathBuf;

use serde_json::json;

use crate::proto::{Handled, Req};

pub use cache::{cached, uri_for};
pub use image_job::helper_main;
pub use sandbox::jail_main;

/// The spec's size buckets.
#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub enum Size {
    Normal,
    Large,
    XLarge,
    XXLarge,
}

impl Size {
    pub fn parse(name: &str) -> Option<Size> {
        match name {
            "normal" => Some(Size::Normal),
            "large" => Some(Size::Large),
            "x-large" => Some(Size::XLarge),
            "xx-large" => Some(Size::XXLarge),
            _ => None,
        }
    }

    /// Directory name under the cache root.
    pub fn dir(self) -> &'static str {
        match self {
            Size::Normal => "normal",
            Size::Large => "large",
            Size::XLarge => "x-large",
            Size::XXLarge => "xx-large",
        }
    }

    /// Longest side in pixels.
    pub fn px(self) -> u32 {
        match self {
            Size::Normal => 128,
            Size::Large => 256,
            Size::XLarge => 512,
            Size::XXLarge => 1024,
        }
    }
}

/// Why a thumbnail could not be made.
enum Failure {
    /// Not for this file now (no thumbnailer, a helper is not installed,
    /// too big): no fail marker, a later request may succeed.
    Skip(String),
    /// The file itself is broken: record it in `fail/isla-files`.
    Broken(anyhow::Error),
}

impl From<anyhow::Error> for Failure {
    fn from(error: anyhow::Error) -> Self {
        Failure::Broken(error)
    }
}

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "thumbs" => {
            let paths = match req.strs("paths").and_then(|paths| {
                paths.iter().try_for_each(|path| {
                    crate::drive::refuse(path)?;
                    crate::drive::refuse_packed(path)
                })?;
                Ok(paths)
            }) {
                Ok(paths) => paths,
                Err(error) => {
                    req.err(error);
                    return Ok(());
                }
            };
            let name = req.str_or("size", "large");
            let Some(size) = Size::parse(&name) else {
                req.err(format!("unknown thumbnail size `{name}`"));
                return Ok(());
            };
            // Reply first: the events for these paths must follow it.
            req.ok(json!({}));
            queue::start_workers();
            queue::QUEUE.push(paths.into_iter().map(PathBuf::from), size);
            Ok(())
        }
        _ => Err(req),
    }
}
