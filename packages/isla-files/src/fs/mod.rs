//! Browsing and file operations. PROTOCOL.md, "Browsing", "Operations",
//! "Opening", "Shelf", and `recents` from "Search, recents".

mod args;
mod clip;
mod edit;
pub mod jobs;
mod list;
pub mod names;
mod open_cmds;
mod openwith;
mod operate;
mod order;
mod places;
pub mod recents;
mod shelf;
pub mod sys;
mod trash;
pub mod watch;

use anyhow::anyhow;
use serde_json::{Value, json};

use crate::proto::{Handled, Req};
use args::{path_arg, sort_arg};

/// Background watchers (directories, trash, mounts, drives), started once.
pub fn start() {
    watch::start();
}

/// Serves the commands of this module; `Err(req)` for any other.
pub fn handle(req: Req) -> Handled {
    browse(req)
        .or_else(operate::operate)
        .or_else(operate::job_control)
        .or_else(open_cmds::open)
        .or_else(open_cmds::shelf_cmd)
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
