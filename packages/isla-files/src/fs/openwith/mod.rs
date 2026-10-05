//! Open with: desktop entries, `mimeapps.list` defaults and associations,
//! `mimeinfo.cache`, Exec field codes, and launching apps in their own
//! systemd scope so they outlive the island.
//!
//! This root holds the request glue (`apps`, `open`); parsing, lookup,
//! expansion and spawning live in the submodules.

mod desktop;
mod exec;
mod launch;
mod mimeapps;
#[cfg(test)]
mod tests;

use std::collections::HashMap;
use std::path::{Path, PathBuf};

use anyhow::{Result, bail};
use serde_json::{Value, json};

use desktop::{App, all_apps};
use exec::{expand_exec, split_exec};
use launch::launch;
use mimeapps::{Associations, mime_chain};

/// The `apps` reply for `path`.
pub fn apps_for(path: &Path) -> Value {
    let (apps, order) = all_apps();
    let assoc = Associations::load();
    let (mime, chain) = mime_chain(path);
    let default = chain.iter().find_map(|m| assoc.default_for(m, &apps));
    let mut ids: Vec<String> = default.iter().cloned().collect();
    for m in &chain {
        for id in assoc.associated(m, &apps, &order) {
            if !ids.contains(&id) {
                ids.push(id);
            }
        }
    }
    let list: Vec<Value> = ids
        .iter()
        .filter_map(|id| {
            let app = &apps[id];
            let is_default = default.as_deref() == Some(id.as_str());
            // Hidden and NoDisplay apps stay out of the list unless they are the default.
            if (app.no_display || app.hidden) && !is_default {
                return None;
            }
            Some(json!({ "id": id, "name": app.name, "icon": app.icon, "default": is_default }))
        })
        .collect();
    json!({ "mime": mime, "apps": list })
}

/// Files grouped by the desktop id that opens them (`None`: no app claims
/// them), in request order.
type Groups = Vec<(Option<String>, Vec<PathBuf>)>;

/// Opens `paths` with `app` (a desktop id) or each file's default app.
/// Folders only open when an app is named (the island browses them).
pub fn open(paths: &[PathBuf], app: Option<&str>) -> Result<()> {
    let (apps, order) = all_apps();
    let assoc = Associations::load();
    for (id, files) in group_by_app(paths, app, &apps, &order, &assoc)? {
        match id {
            Some(id) => open_with(&apps[&id], &files)?,
            None => {
                // Nobody claims the type: let xdg-open try its own rules.
                for file in files {
                    launch(&["xdg-open".to_owned(), file.to_string_lossy().into_owned()])?;
                }
            }
        }
    }
    Ok(())
}

/// Groups files by the app that opens them, keeping the request order.
fn group_by_app(
    paths: &[PathBuf],
    app: Option<&str>,
    apps: &HashMap<String, App>,
    order: &[String],
    assoc: &Associations,
) -> Result<Groups> {
    let mut groups: Groups = Vec::new();
    for path in paths {
        if std::fs::symlink_metadata(path).is_err() {
            bail!("{} does not exist", path.display());
        }
        let id = match app {
            Some(id) => {
                if !apps.contains_key(id) {
                    bail!("no application {id}");
                }
                Some(id.to_owned())
            }
            None if path.is_dir() => continue,
            None => {
                let (_, chain) = mime_chain(path);
                chain.iter().find_map(|m| assoc.default_for(m, apps)).or_else(|| {
                    chain.iter().find_map(|m| assoc.associated(m, apps, order).into_iter().next())
                })
            }
        };
        match groups.iter_mut().find(|(g, _)| *g == id) {
            Some((_, files)) => files.push(path.clone()),
            None => groups.push((id, vec![path.clone()])),
        }
    }
    Ok(groups)
}

/// Launches `app` on `files` and records the regular files as recent.
fn open_with(app: &App, files: &[PathBuf]) -> Result<()> {
    for argv in expand_exec(&app.exec, files)? {
        launch(&argv)?;
    }
    for file in files.iter().filter(|f| f.is_file()) {
        let exec_name = split_exec(&app.exec).ok().and_then(|a| a.into_iter().next()).unwrap_or_default();
        if let Err(error) = super::recents::record(file, &app.name, &exec_name) {
            eprintln!("isla-files: recent files: {error:#}");
        }
    }
    Ok(())
}
