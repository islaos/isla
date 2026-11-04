//! The Google accounts: rclone remotes of type `drive`, their places and
//! listings, and the commands on them (mkdir, copy, connect, rename).

mod about;
mod accounts;
mod cache;
mod connect;
mod copy;
mod list;
#[cfg(test)]
mod tests;

use std::path::PathBuf;

use anyhow::{Result, bail};
use serde_json::json;

use super::config::{self, Account};
use super::path::{DrivePath, valid_remote};
use crate::proto::{Handled, Req};

pub use about::{after_runs, places, refresh_all};
pub use accounts::accounts;
pub use cache::known;
pub use list::{list, stat};

/// Serves the account commands; `Err(req)` for any other.
pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "driveMkdir" => req.spawn(|r| {
            let dir = DrivePath::parse(&r.str("dir")?)?;
            copy::mkdir(&dir, &r.str("name")?)
        }),
        "driveCopy" => req.spawn(|r| {
            let dest = DrivePath::parse(&r.str("dest")?)?;
            copy::refuse_repository(&dest)?;
            Ok(json!({ "job": copy::start(sources(r)?, dest) }))
        }),
        "driveConnect" => req.spawn(|r| connect::connect(&r.str("label")?)),
        "driveReconnect" => req.spawn(|r| connect::reconnect(&r.str("remote")?)),
        "driveConnectCancel" => req.spawn(|r| Ok(connect::cancel(&r.str("remote")?))),
        "driveRename" => req.spawn(|r| rename(&r.str("remote")?, &r.str("label")?)),
        _ => return Err(req),
    }
    Ok(())
}

/// `driveCopy`'s `sources`: local absolute paths, at least one.
fn sources(req: &Req) -> Result<Vec<PathBuf>> {
    let paths = req.strs("sources")?;
    if paths.is_empty() {
        bail!("`sources` is empty");
    }
    paths
        .into_iter()
        .map(|path| {
            super::path::refuse(&path)?;
            let path = PathBuf::from(path);
            if !path.is_absolute() {
                bail!("not an absolute path: {}", path.display());
            }
            Ok(path)
        })
        .collect()
}

/// Every remote's name and type in `rclone listremotes --long` output.
pub fn parse_remotes(text: &str) -> Vec<(String, String)> {
    text.lines()
        .filter_map(|line| line.split_once(':'))
        .map(|(name, kind)| (name.trim().to_owned(), kind.trim().to_owned()))
        .filter(|(name, _)| !name.is_empty())
        .collect()
}

/// `driveRename`: a new label for an account ("" for the default one).
fn rename(remote: &str, label: &str) -> Result<serde_json::Value> {
    if !valid_remote(remote) {
        bail!("not an account: {remote}");
    }
    let label = label.trim().to_owned();
    config::update(|config| {
        if label.is_empty() {
            config.accounts.remove(remote);
        } else {
            config.accounts.insert(remote.to_owned(), Account { label });
        }
        Ok(())
    })?;
    accounts::forget();
    crate::fs::watch::places_changed();
    Ok(json!({}))
}
