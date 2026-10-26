//! What to watch so a listing goes stale only with an event: in the Steam
//! root's `steamapps`, libraryfolders.vdf and Wallpaper Engine's manifest;
//! every content dir, then their item dirs, then subfolders (breadth first
//! across libraries, so the budget keeps every library's items); for a
//! Wallpaper Engine library whose content dir or drive is missing, the
//! nearest folder that exists, for the one name on the way. Plus each
//! Wallpaper Engine library's state, which a mount-only wake compares.

use std::path::{Path, PathBuf};

use super::{roots, state};
use crate::sandbox;

/// inotify watches at most; past it the deepest folders go unwatched.
pub const MAX_WATCHES: usize = 4096;
/// Folder levels watched under an item dir (a video in `media/clips/`).
const ITEM_DEPTH: usize = 3;

/// A folder, and the names in it whose changes count (empty: any).
#[derive(Debug, PartialEq)]
pub struct Target {
    pub dir: PathBuf,
    pub only: Vec<String>,
}

#[derive(Debug, Default, PartialEq)]
pub struct Targets {
    /// Folders to watch, never symlinks (inotify gets IN_DONT_FOLLOW).
    pub dirs: Vec<Target>,
    /// Some library holds Wallpaper Engine: its drive's unmount and mount
    /// show in /proc/self/mountinfo (a bind mount sends no inotify
    /// IN_UNMOUNT, and a mount over a folder no event at all).
    pub mounts: bool,
    /// Each Wallpaper Engine library's path and state.
    pub states: Vec<(String, &'static str)>,
}

impl Targets {
    /// False once the budget is spent. A folder already in gets the union
    /// of the names (any, if either takes any).
    fn push(&mut self, dir: PathBuf, only: Vec<String>) -> bool {
        if let Some(have) = self.dirs.iter_mut().find(|t| t.dir == dir) {
            if have.only.is_empty() || only.is_empty() {
                have.only.clear();
            } else {
                for name in only {
                    if !have.only.contains(&name) {
                        have.only.push(name);
                    }
                }
            }
            return true;
        }
        if self.dirs.len() >= MAX_WATCHES {
            return false;
        }
        if sandbox::path_allowed(&dir) {
            self.dirs.push(Target { dir, only });
        }
        true
    }
}

/// Each Wallpaper Engine library's path and state: what a mount changes.
pub fn states(root: &Path) -> Vec<(String, &'static str)> {
    let libraries = roots::libraries(root).unwrap_or_default();
    libraries.into_iter().filter(|l| l.we).map(|l| (l.path.clone(), state(Path::new(&l.path)))).collect()
}

/// The watch set for the Steam root `root`; `stopped` is asked between
/// folders, and a walk told to stop ends early (its set is thrown away).
pub fn targets(root: &Path, stopped: &dyn Fn() -> bool) -> Targets {
    let mut out = Targets::default();
    let manifest = format!("appmanifest_{}.acf", roots::APPID);
    let (dir, only) = nearest(&root.join("steamapps"), &["libraryfolders.vdf", &manifest]);
    out.push(dir, only);
    let Some(libraries) = roots::libraries(root) else { return out };
    out.mounts = libraries.iter().any(|library| library.we);
    let mut contents = Vec::new();
    for library in &libraries {
        let base = Path::new(&library.path);
        let content = base.join(format!("steamapps/workshop/content/{}", roots::APPID));
        let state = state(base);
        if library.we {
            out.states.push((library.path.clone(), state));
        }
        if state == "ok" && content.is_dir() {
            contents.push(content);
        } else if library.we && state != "unreadable" {
            let (dir, only) = nearest(&content, &[]);
            out.push(dir, only);
        }
    }
    walk(&mut out, contents, stopped);
    out
}

/// The closest folder of `path` that exists: `path` itself, for `names`
/// (empty: any); else an ancestor, for the one name on the way to `path`.
fn nearest(path: &Path, names: &[&str]) -> (PathBuf, Vec<String>) {
    if path.is_dir() {
        return (path.to_path_buf(), names.iter().map(|n| n.to_string()).collect());
    }
    let mut below = path;
    for dir in path.ancestors().skip(1) {
        if dir.is_dir() {
            let name = below.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
            return (dir.to_path_buf(), vec![name]);
        }
        below = dir;
    }
    (PathBuf::from("/"), Vec::new())
}

/// Breadth first from the content dirs: all of them, then every item dir,
/// then each next level down to ITEM_DEPTH; symlinks are never followed
/// (a hostile item's link out).
fn walk(out: &mut Targets, contents: Vec<PathBuf>, stopped: &dyn Fn() -> bool) {
    let mut level = contents;
    for depth in 0..=ITEM_DEPTH + 1 {
        let mut next = Vec::new();
        for dir in &level {
            if stopped() || !out.push(dir.clone(), Vec::new()) {
                return;
            }
            if depth > ITEM_DEPTH {
                continue;
            }
            let Ok(entries) = std::fs::read_dir(dir) else { continue };
            // file_type never follows a link: a symlinked folder is skipped.
            next.extend(
                entries.flatten().filter(|e| e.file_type().is_ok_and(|k| k.is_dir())).map(|e| e.path()),
            );
        }
        level = next;
    }
}
