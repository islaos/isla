//! `isla-files open [PATH|URI...]`: hands paths to the running core over
//! `org.freedesktop.FileManager1`, folders to ShowFolders, files to ShowItems.

use anyhow::{Context, Result};
use zbus::blocking::Connection;

use super::{FILE_MANAGER, FILE_MANAGER_PATH, uri_to_path};

/// `isla-files open [PATH|URI...]`, the Exec of the package's desktop
/// entry: folders open in Files, files show selected in theirs. No
/// argument opens Files where it was.
pub fn open_cli(args: &[String]) -> Result<()> {
    let conn = Connection::session().context("no session bus")?;
    let proxy = zbus::blocking::Proxy::new(&conn, FILE_MANAGER, FILE_MANAGER_PATH, FILE_MANAGER)?;
    let mut folders = Vec::new();
    let mut items = Vec::new();
    for arg in args {
        let uri = arg_uri(arg)?;
        if is_folder(&uri) { folders.push(uri) } else { items.push(uri) }
    }
    if !items.is_empty() {
        proxy.call_method("ShowItems", &(items, ""))?;
    }
    if !folders.is_empty() || args.is_empty() {
        proxy.call_method("ShowFolders", &(folders, ""))?;
    }
    Ok(())
}

/// A command-line argument as a URI: URIs and places pass, paths become
/// absolute `file://` URIs.
fn arg_uri(arg: &str) -> Result<String> {
    if arg.contains("://") || arg.starts_with("trash:") || arg.starts_with("recent:") {
        return Ok(arg.to_owned());
    }
    let path = std::path::absolute(arg).with_context(|| format!("bad path {arg}"))?;
    Ok(crate::thumbs::uri_for(&path))
}

/// Whether `uri` opens as a folder: local directories, places, other
/// schemes and paths that cannot be read all do; local files do not.
fn is_folder(uri: &str) -> bool {
    match uri_to_path(uri) {
        Some(path) if path.starts_with('/') => std::fs::metadata(&path).map(|m| m.is_dir()).unwrap_or(true),
        _ => true,
    }
}
