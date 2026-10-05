//! MIME associations: `mimeapps.list` defaults, added and removed
//! associations, `mimeinfo.cache`, and the MIME lookup chain for a file.

use std::collections::HashMap;
use std::path::{Path, PathBuf};

use super::super::sys;
use super::desktop::{App, application_dirs};

/// One `mimeapps.list`: its three groups, per MIME type.
#[derive(Debug, Default, PartialEq)]
pub struct MimeApps {
    pub defaults: HashMap<String, Vec<String>>,
    pub added: HashMap<String, Vec<String>>,
    pub removed: HashMap<String, Vec<String>>,
}

pub fn parse_mimeapps(text: &str) -> MimeApps {
    let mut out = MimeApps::default();
    let mut group = "";
    for line in text.lines() {
        let line = line.trim();
        if line.starts_with('[') {
            group = match line {
                "[Default Applications]" => "default",
                "[Added Associations]" | "[MIME Cache]" => "added",
                "[Removed Associations]" => "removed",
                _ => "",
            };
            continue;
        }
        let Some((mime, ids)) = line.split_once('=') else { continue };
        let target = match group {
            "default" => &mut out.defaults,
            "added" => &mut out.added,
            "removed" => &mut out.removed,
            _ => continue,
        };
        let list = target.entry(mime.trim().to_owned()).or_default();
        list.extend(ids.split(';').map(str::trim).filter(|id| !id.is_empty()).map(str::to_owned));
    }
    out
}

/// `mimeapps.list` files in lookup order (most important first).
fn mimeapps_files() -> Vec<PathBuf> {
    let desktops: Vec<String> = std::env::var("XDG_CURRENT_DESKTOP")
        .unwrap_or_default()
        .split(':')
        .filter(|d| !d.is_empty())
        .map(|d| d.to_lowercase())
        .collect();
    let mut dirs = vec![sys::config_home()];
    dirs.extend(sys::config_dirs());
    dirs.push(sys::data_home().join("applications"));
    dirs.extend(sys::data_dirs().into_iter().map(|d| d.join("applications")));
    let mut files = Vec::new();
    for dir in dirs {
        for desktop in &desktops {
            files.push(dir.join(format!("{desktop}-mimeapps.list")));
        }
        files.push(dir.join("mimeapps.list"));
    }
    files
}

/// Everything known about associations, in lookup order.
pub struct Associations {
    lists: Vec<MimeApps>,
    caches: Vec<MimeApps>,
}

impl Associations {
    pub fn load() -> Associations {
        let read = |p: PathBuf| std::fs::read_to_string(p).ok().map(|t| parse_mimeapps(&t));
        let lists = mimeapps_files().into_iter().filter_map(read).collect();
        let caches =
            application_dirs().into_iter().map(|d| d.join("mimeinfo.cache")).filter_map(read).collect();
        Associations { lists, caches }
    }

    #[cfg(test)]
    pub fn from_texts(lists: &[&str], caches: &[&str]) -> Associations {
        Associations {
            lists: lists.iter().map(|t| parse_mimeapps(t)).collect(),
            caches: caches.iter().map(|t| parse_mimeapps(t)).collect(),
        }
    }

    fn removed(&self, mime: &str) -> Vec<&String> {
        self.lists.iter().filter_map(|l| l.removed.get(mime)).flatten().collect()
    }

    /// The default app for `mime`: the first installed `Default
    /// Applications` entry, else the most preferred association.
    pub fn default_for(&self, mime: &str, apps: &HashMap<String, App>) -> Option<String> {
        for list in &self.lists {
            if let Some(id) = list.defaults.get(mime).into_iter().flatten().find(|id| apps.contains_key(*id))
            {
                return Some(id.clone());
            }
        }
        self.associated(mime, apps, &[]).into_iter().next()
    }

    /// Apps that handle `mime`, most preferred first: added associations,
    /// then `mimeinfo.cache`, then any entry declaring it, minus removed.
    pub fn associated(&self, mime: &str, apps: &HashMap<String, App>, order: &[String]) -> Vec<String> {
        let removed = self.removed(mime);
        let mut out: Vec<String> = Vec::new();
        let mut push = |id: &String| {
            if apps.contains_key(id) && !removed.contains(&id) && !out.contains(id) {
                out.push(id.clone());
            }
        };
        self.lists.iter().filter_map(|l| l.added.get(mime)).flatten().for_each(&mut push);
        self.caches.iter().filter_map(|c| c.added.get(mime)).flatten().for_each(&mut push);
        // A stale or missing cache must not hide installed apps.
        order.iter().filter(|id| apps[*id].mime.iter().any(|m| m == mime)).for_each(&mut push);
        out
    }
}

/// The MIME types to look up for a file, most specific first: its own,
/// then `text/plain` for text and code.
pub fn mime_chain(path: &Path) -> (String, Vec<String>) {
    let dir = path.is_dir();
    let name = path.file_name().and_then(|n| n.to_str()).unwrap_or("");
    let mime = crate::entry::mime_of(name, dir);
    let kind = crate::entry::kind_of(name, &mime, dir, false);
    let mut chain = vec![mime.clone()];
    if matches!(kind, "text" | "code") || mime.starts_with("text/") {
        chain.push("text/plain".into());
    }
    chain.dedup();
    (mime, chain)
}
