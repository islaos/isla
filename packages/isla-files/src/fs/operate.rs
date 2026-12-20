//! Operation commands: copy, move, archives, trash, delete and job control.

use anyhow::{Result, anyhow, bail};
use serde_json::{Value, json};

use super::args::{absolute, job, path_arg, paths_arg};
use super::edit;
use super::jobs::{self, Policy, archive};
use crate::proto::{Handled, Req};

/// Operations: copy, move, archives, trash, delete, rename and create.
pub(super) fn operate(req: Req) -> Handled {
    let result = match req.cmd.as_str() {
        "copy" | "move" => start_transfer(&req, req.cmd == "move"),
        "extract" => start_extract(&req),
        "compress" => start_compress(&req),
        "trash" => paths_arg(&req, "paths")
            .map(|paths| job(jobs::spawn("trash", Policy::Ask, move |run| jobs::trash_paths(run, &paths)))),
        "delete" => paths_arg(&req, "paths")
            .map(|paths| job(jobs::spawn("delete", Policy::Ask, move |run| jobs::delete_paths(run, &paths)))),
        "restore" => paths_arg(&req, "paths").map(|paths| {
            job(jobs::spawn("restore", Policy::Ask, move |run| jobs::restore_paths(run, &paths)))
        }),
        "rename" => edit::rename(&req),
        "mkdir" | "newFile" => edit::create(&req, req.cmd == "mkdir"),
        _ => return Err(req),
    };
    req.finish(result);
    Ok(())
}

/// Running jobs: emptying the trash, cancelling, answering conflicts.
pub(super) fn job_control(req: Req) -> Handled {
    match req.cmd.as_str() {
        "emptyTrash" => req.ok(job(jobs::spawn("emptyTrash", Policy::Ask, jobs::empty_trash))),
        "cancel" => {
            let result = jobs::cancel(req.u64("job", 0)).map(|_| json!({}));
            req.finish(result);
        }
        "resolve" => {
            let result = jobs::resolve(req.u64("job", 0), &req.str_or("action", ""), req.bool("all", false))
                .map(|_| json!({}));
            req.finish(result);
        }
        _ => return Err(req),
    }
    Ok(())
}

pub(super) fn start_transfer(req: &Req, mv: bool) -> Result<Value> {
    let sources = paths_arg(req, "sources")?;
    let dest = path_arg(req, "dest")?;
    let policy = Policy::parse(&req.str_or("conflict", "ask"))?;
    let kind = if mv { "move" } else { "copy" };
    Ok(job(jobs::spawn(kind, policy, move |run| jobs::transfer(run, &sources, &dest, mv))))
}

pub(super) fn start_extract(req: &Req) -> Result<Value> {
    let paths = paths_arg(req, "paths")?;
    let dest = req.opt_str("dest").map(absolute).transpose()?;
    let folder = match req.str_or("mode", "smart").as_str() {
        "smart" => false,
        "folder" => true,
        other => bail!("unknown extract mode `{other}`"),
    };
    let policy = Policy::parse(&req.str_or("conflict", "ask"))?;
    Ok(job(jobs::spawn("extract", policy, move |run| archive::extract(run, &paths, dest.as_deref(), folder))))
}

pub(super) fn start_compress(req: &Req) -> Result<Value> {
    let paths = paths_arg(req, "paths")?;
    let dest = match req.opt_str("dest") {
        Some(dest) => absolute(dest)?,
        None => paths[0].parent().ok_or_else(|| anyhow!("cannot compress /"))?.to_path_buf(),
    };
    let name = req.opt_str("name").filter(|name| !name.is_empty());
    let format = archive::Format::parse(&req.str_or("format", "zip"))?;
    let policy = Policy::parse(&req.str_or("conflict", "ask"))?;
    Ok(job(jobs::spawn("compress", policy, move |run| {
        archive::compress(run, &paths, &dest, name.as_deref(), format)
    })))
}
