//! The core on the session bus: `org.freedesktop.FileManager1` (other apps'
//! "Show in folder") and the xdg-desktop-portal FileChooser backend
//! (`org.freedesktop.impl.portal.FileChooser`, every app's file dialog).
//! Calls become `show` and `pick` events for the island; the island answers
//! picks with `pickAnswer`. PROTOCOL.md, "Desktop integration".
//!
//! Also the two command lines the package's desktop entry and D-Bus
//! activation files run: `isla-files open` and `isla-files wake`.

mod chooser;
mod file_manager;
mod open;
mod options;
mod pick_event;
mod picks;
mod results;
mod uri;
mod wake;

use std::sync::OnceLock;

use anyhow::Result;
use zbus::blocking::Connection;
use zbus::fdo::RequestNameFlags;

use crate::proto::{Handled, Req};

pub use open::open_cli;
pub use uri::uri_to_path;
pub use wake::wake;

pub const FILE_MANAGER: &str = "org.freedesktop.FileManager1";
const FILE_MANAGER_PATH: &str = "/org/freedesktop/FileManager1";
pub const PORTAL: &str = "org.freedesktop.impl.portal.desktop.isla";
const PORTAL_PATH: &str = "/org/freedesktop/portal/desktop";

/// Kept for the life of the process: dropping it would give the names up.
static CONNECTION: OnceLock<Connection> = OnceLock::new();

/// Takes the names on the session bus. Without a bus (tests, a bare TTY)
/// the core still browses; it just cannot serve other apps.
pub fn start() {
    // Set when the Files app is off: the desktop's own file manager and
    // chooser keep their names.
    if std::env::var_os("ISLA_FILES_NO_BUS").is_some() {
        return;
    }
    match serve() {
        Ok(conn) => {
            let _ = CONNECTION.set(conn);
        }
        Err(error) => eprintln!("isla-files: session bus: {error:#}"),
    }
}

fn serve() -> Result<Connection> {
    let conn = zbus::blocking::connection::Builder::session()?
        .serve_at(FILE_MANAGER_PATH, file_manager::FileManager)?
        .serve_at(PORTAL_PATH, chooser::FileChooser)?
        .build()?;
    // Take the names over from a file manager that lets go of them
    // (Nautilus does), else wait in the queue for them.
    for name in [FILE_MANAGER, PORTAL] {
        match conn.request_name_with_flags(name, RequestNameFlags::ReplaceExisting.into()) {
            Ok(reply) => eprintln!("isla-files: {name}: {reply:?}"),
            Err(error) => eprintln!("isla-files: {name}: {error}"),
        }
    }
    Ok(conn)
}

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "pickAnswer" => {
            let result = picks::answer(&req);
            req.finish(result);
        }
        _ => return Err(req),
    }
    Ok(())
}
