//! Argument helpers shared by the command handlers: absolute paths, sort specs, job replies.

use std::path::PathBuf;

use anyhow::{Result, bail};
use serde_json::{Value, json};

use super::order;
use crate::proto::Req;

pub(super) fn job(id: u64) -> Value {
    json!({ "job": id })
}

pub(super) fn absolute(path: String) -> Result<PathBuf> {
    crate::drive::refuse(&path)?;
    let path = PathBuf::from(path);
    if !path.is_absolute() {
        bail!("not an absolute path: {}", path.display());
    }
    Ok(path)
}

pub(super) fn path_arg(req: &Req, key: &str) -> Result<PathBuf> {
    absolute(req.str(key)?)
}

/// The optional `sort` argument (PROTOCOL.md, "Order").
pub(super) fn sort_arg(req: &Req) -> Result<Option<order::Spec>> {
    req.get("sort").map(order::Spec::parse).transpose()
}

pub(super) fn paths_arg(req: &Req, key: &str) -> Result<Vec<PathBuf>> {
    let paths = req.strs(key)?.into_iter().map(absolute).collect::<Result<Vec<_>>>()?;
    if paths.is_empty() {
        bail!("`{key}` is empty");
    }
    Ok(paths)
}
