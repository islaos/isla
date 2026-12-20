//! Renaming and creating files and folders.

use std::fs::OpenOptions;
use std::os::unix::fs::MetadataExt;
use std::path::Path;

use anyhow::{Result, anyhow, bail};
use serde_json::{Value, json};

use super::args::path_arg;
use super::jobs;
use super::{names, sys};
use crate::proto::Req;

pub(super) fn rename(req: &Req) -> Result<Value> {
    let path = path_arg(req, "path")?;
    let name = req.str("name")?;
    names::check_name(&name)?;
    let parent = path.parent().ok_or_else(|| anyhow!("cannot rename /"))?;
    let target = parent.join(&name);
    if target == path {
        return Ok(json!({ "path": target.to_string_lossy() }));
    }
    let source = std::fs::symlink_metadata(&path).map_err(|e| sys::io_err(e, &path))?;
    if let Ok(existing) = std::fs::symlink_metadata(&target) {
        // Case-only renames on case-insensitive drives see themselves.
        let same = existing.ino() == source.ino() && existing.dev() == source.dev();
        if !same {
            bail!("“{name}” already exists");
        }
        std::fs::rename(&path, &target).map_err(|e| sys::io_err(e, &path))?;
    } else {
        jobs::rename_noreplace(&path, &target).map_err(|e| sys::io_err(e, &path))?;
    }
    Ok(json!({ "path": target.to_string_lossy() }))
}

pub(super) fn create(req: &Req, dir: bool) -> Result<Value> {
    let parent = path_arg(req, "dir")?;
    let name = req.str("name")?;
    names::check_name(&name)?;
    // Another process may take the name between the check and the create:
    // retry with the next number.
    for _ in 0..100 {
        let target = names::numbered(&parent, &name, dir);
        let made = if dir {
            std::fs::create_dir(&target)
        } else {
            OpenOptions::new().write(true).create_new(true).open(&target).map(drop)
        };
        match made {
            Ok(()) => return Ok(json!({ "path": target.to_string_lossy() })),
            Err(e) if e.kind() == std::io::ErrorKind::AlreadyExists => continue,
            Err(e) => return Err(sys::io_err(e, Path::new(&parent))),
        }
    }
    bail!("no free name for “{name}”")
}
