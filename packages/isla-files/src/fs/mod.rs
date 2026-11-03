//! Browsing and file operations. PROTOCOL.md, "Browsing", "Operations",
//! "Opening", "Shelf", and `recents` from "Search, recents".

mod clip;
pub mod jobs;
mod list;
pub mod names;
mod openwith;
mod order;
mod places;
pub mod recents;
mod shelf;
pub mod sys;
mod trash;
pub mod watch;

use std::fs::OpenOptions;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

use anyhow::{Result, anyhow, bail};
use serde_json::{Value, json};

use crate::proto::{Handled, Req};
use jobs::{Policy, archive};

/// Background watchers (directories, trash, mounts, drives), started once.
pub fn start() {
    watch::start();
}

/// Serves the commands of this module; `Err(req)` for any other.
pub fn handle(req: Req) -> Handled {
    browse(req).or_else(operate).or_else(job_control).or_else(open).or_else(shelf_cmd)
}

/// Browsing: places, listings, details, recents and watched directories.
fn browse(req: Req) -> Handled {
    match req.cmd.as_str() {
        "places" => req.spawn(|_| Ok(places::places())),
        "list" => req.spawn(|r| {
            let spec = sort_arg(r)?;
            let reply = list::list(&r.str("path")?, r.bool("hidden", false))?;
            let replaces = r.opt_str("replaces");
            let reply = match (spec, reply) {
                (Some(spec), Value::Object(map)) => {
                    order::listing(map, spec, r.bool("keep", false), replaces.as_deref())
                }
                (_, reply) => reply,
            };
            Ok(r.send_parts(reply, "entries", r.u64("page", 0) as usize))
        }),
        "sort" => req.spawn(|r| {
            let spec = sort_arg(r)?.ok_or_else(|| anyhow!("missing object `sort`"))?;
            order::resort(&r.str("listing")?, spec)
        }),
        "watch" => {
            let result = req.strs("paths").map(|paths| {
                watch::set(&paths);
                json!({})
            });
            req.finish(result);
        }
        "stat" => req.spawn(|r| list::stat(&path_arg(r, "path")?)),
        "du" => req.spawn(|r| list::du(&path_arg(r, "path")?)),
        "complete" => req.spawn(|r| list::complete(&r.str("prefix")?)),
        "recents" => req.spawn(|r| {
            let mut entries = recents::recents(r.u64("limit", 50) as usize);
            if let Some(spec) = sort_arg(r)? {
                order::sort(&mut entries, spec);
            }
            Ok(json!({ "entries": entries }))
        }),
        _ => return Err(req),
    }
    Ok(())
}

/// Operations: copy, move, archives, trash, delete, rename and create.
fn operate(req: Req) -> Handled {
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
        "rename" => rename(&req),
        "mkdir" | "newFile" => create(&req, req.cmd == "mkdir"),
        _ => return Err(req),
    };
    req.finish(result);
    Ok(())
}

/// Running jobs: emptying the trash, cancelling, answering conflicts.
fn job_control(req: Req) -> Handled {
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

/// Opening: apps, the clipboard, mounting drives and bookmarking folders.
fn open(req: Req) -> Handled {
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
fn shelf_cmd(req: Req) -> Handled {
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

fn job(id: u64) -> Value {
    json!({ "job": id })
}

fn absolute(path: String) -> Result<PathBuf> {
    crate::drive::refuse(&path)?;
    let path = PathBuf::from(path);
    if !path.is_absolute() {
        bail!("not an absolute path: {}", path.display());
    }
    Ok(path)
}

fn path_arg(req: &Req, key: &str) -> Result<PathBuf> {
    absolute(req.str(key)?)
}

/// The optional `sort` argument (PROTOCOL.md, "Order").
fn sort_arg(req: &Req) -> Result<Option<order::Spec>> {
    req.get("sort").map(order::Spec::parse).transpose()
}

fn paths_arg(req: &Req, key: &str) -> Result<Vec<PathBuf>> {
    let paths = req.strs(key)?.into_iter().map(absolute).collect::<Result<Vec<_>>>()?;
    if paths.is_empty() {
        bail!("`{key}` is empty");
    }
    Ok(paths)
}

fn start_transfer(req: &Req, mv: bool) -> Result<Value> {
    let sources = paths_arg(req, "sources")?;
    let dest = path_arg(req, "dest")?;
    let policy = Policy::parse(&req.str_or("conflict", "ask"))?;
    let kind = if mv { "move" } else { "copy" };
    Ok(job(jobs::spawn(kind, policy, move |run| jobs::transfer(run, &sources, &dest, mv))))
}

fn start_extract(req: &Req) -> Result<Value> {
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

fn start_compress(req: &Req) -> Result<Value> {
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

fn rename(req: &Req) -> Result<Value> {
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

fn create(req: &Req, dir: bool) -> Result<Value> {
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
