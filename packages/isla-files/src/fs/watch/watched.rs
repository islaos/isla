// The watched sets: directories, trash, bookmarks and Drive's folders.

use super::*;

/// Replaces the set of watched directories; Drive paths are ignored.
pub fn set(paths: &[String]) {
    let Some(watcher) = WATCHER.get() else { return };
    let mut state = lock(&watcher.state);
    let old: Vec<(String, i32)> = state.user.drain().collect();
    for (path, wd) in old {
        if !paths.contains(&path) {
            watcher.detach(&mut state, wd, &path);
        } else {
            state.user.insert(path, wd);
        }
    }
    for path in paths {
        if state.user.contains_key(path) || crate::drive::is_drive(path) {
            continue;
        }
        if let Some(wd) = watcher.attach(&mut state, Path::new(path), path) {
            state.user.insert(path.clone(), wd);
        }
    }
}

/// Re-reads which trash directories exist (after a trash job may have
/// made one, or a mount came or went). Returns whether a new one is now
/// watched: its first changes happened before the watch, so callers
/// report them.
pub fn refresh_trash() -> bool {
    let Some(watcher) = WATCHER.get() else { return false };
    let dirs = trash::watch_dirs();
    let mut state = lock(&watcher.state);
    let old: Vec<(PathBuf, i32)> = state.trash.drain().collect();
    for (dir, wd) in old {
        if dirs.contains(&dir) {
            state.trash.insert(dir, wd);
        } else {
            watcher.detach(&mut state, wd, TRASH);
        }
    }
    let mut added = false;
    for dir in dirs {
        if state.trash.contains_key(&dir) {
            continue;
        }
        if let Some(wd) = watcher.attach(&mut state, &dir, TRASH) {
            state.trash.insert(dir, wd);
            added = true;
        }
    }
    added
}

/// After a job that touched the trash: watch any trash it created, and
/// report the change if that watch came too late to see it.
pub fn trash_job_done() {
    if refresh_trash() {
        crate::proto::event("dirChanged", json!({ "path": TRASH }));
        places_changed();
    }
}

/// The directories to watch for the GTK bookmarks, and the names in them
/// that concern it: the file's directory, or the config directory until
/// that exists, plus the target's directory when the file is a symlink
/// (a dotfiles manager's).
pub(super) fn bookmark_watch() -> (Vec<PathBuf>, Vec<Vec<u8>>) {
    let file = super::super::places::bookmarks_file();
    let dir = file.parent().map(Path::to_path_buf).unwrap_or_default();
    let mut dirs = vec![if dir.is_dir() { dir.clone() } else { super::super::sys::config_home() }];
    let mut names = vec![b"bookmarks".to_vec(), b"gtk-3.0".to_vec()];
    if let Ok(real) = std::fs::canonicalize(&file)
        && let (Some(parent), Some(name)) = (real.parent(), real.file_name())
        && std::fs::canonicalize(&dir).ok().as_deref() != Some(parent)
    {
        dirs.push(parent.to_path_buf());
        names.push(name.as_bytes().to_vec());
    }
    (dirs, names)
}

/// Watches the directories of the GTK bookmarks (`bookmark_watch`), so
/// edits from other apps update the places. Adds the watches again each
/// time: a directory swapped for another gets a new descriptor, and the
/// old one goes.
pub(super) fn refresh_bookmarks() {
    let Some(watcher) = WATCHER.get() else { return };
    let (dirs, names) = bookmark_watch();
    let mut state = lock(&watcher.state);
    let fresh: Vec<i32> = dirs.iter().filter_map(|dir| watcher.attach(&mut state, dir, BOOKMARKS)).collect();
    for wd in std::mem::take(&mut state.bookmarks) {
        if !fresh.contains(&wd) {
            watcher.detach(&mut state, wd, BOOKMARKS);
        }
    }
    state.bookmarks = fresh;
    state.bookmark_names = names;
}

/// Watches Drive's config directory and its run state directory, made
/// first so their first files are seen; again after each report, as for
/// the bookmarks.
pub(super) fn refresh_drive() {
    let Some(watcher) = WATCHER.get() else { return };
    let (config, state_dir) = crate::drive::watch_dirs();
    let mut state = lock(&watcher.state);
    let mut fresh = Vec::new();
    for (dir, label) in [(config, DRIVE_CONFIG), (state_dir, DRIVE_STATE)] {
        let _ = std::fs::DirBuilder::new().recursive(true).mode(0o700).create(&dir);
        fresh.extend(watcher.attach(&mut state, &dir, label));
    }
    for wd in std::mem::take(&mut state.drive) {
        if !fresh.contains(&wd) {
            watcher.detach(&mut state, wd, DRIVE_CONFIG);
            watcher.detach(&mut state, wd, DRIVE_STATE);
        }
    }
    state.drive = fresh;
}

/// Marks the places as changed; the loop reports it once things settle.
pub fn places_changed() {
    let Some(watcher) = WATCHER.get() else { return };
    watcher.mark_places();
    watcher.poke();
}
