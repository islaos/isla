//! The sidebar: home, recent, XDG user directories, GTK bookmarks,
//! removable drives (udisks2 over D-Bus), other user mounts (mountinfo),
//! Google Drive accounts (drive/) and the trash. Also mount, unmount and
//! eject.

mod bookmarks;
mod drives;
mod mount;
mod mounts;
mod udisks;
mod user_dirs;

use std::path::{Path, PathBuf};

use serde_json::{Value, json};

use super::sys;
use crate::entry::home;

pub use bookmarks::{add as add_bookmark, file as bookmarks_file, remove as remove_bookmark};
pub use mount::{mount, unmount};
pub use udisks::watch_udisks;

fn place(name: &str, path: &str, icon: &str, kind: &str) -> Value {
    let (free, total) = if path.starts_with('/') { sys::space(Path::new(path)) } else { (0, 0) };
    json!({
        "name": name, "path": path, "icon": icon, "kind": kind, "device": "",
        "removable": false, "mounted": true, "canEject": false, "free": free, "total": total,
    })
}

fn display_name(path: &Path) -> String {
    path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_else(|| path.display().to_string())
}

/// The local paths of `places`.
fn paths(places: &[Value]) -> impl Iterator<Item = PathBuf> + '_ {
    places.iter().filter_map(|p| p["path"].as_str().filter(|p| p.starts_with('/')).map(PathBuf::from))
}

/// The `places` reply.
pub fn places() -> Value {
    let home = home();
    let home_str = home.to_string_lossy().into_owned();
    let mut list =
        vec![place("Home", &home_str, "home", "home"), place("Recent", "recent:", "recent", "recent")];
    let users = user_dirs::user_places(&home);
    let drives = drives::drives().unwrap_or_else(|e| {
        eprintln!("isla-files: udisks2: {e:#}");
        Vec::new()
    });
    let mounted: Vec<String> = paths(&drives).map(|p| p.to_string_lossy().into_owned()).collect();
    let mounts = mounts::other_mounts(&mounted);
    let seen =
        std::iter::once(home).chain(paths(&users)).chain(paths(&drives)).chain(paths(&mounts)).collect();
    list.extend(users);
    list.extend(bookmarks::places(seen));
    list.extend(drives);
    list.extend(mounts);
    list.extend(crate::drive::places());
    let count = super::trash::count();
    let mut trash = place("Trash", "trash:", "trash", "trash");
    let (free, total) = sys::space(&super::trash::home_trash());
    trash["free"] = free.into();
    trash["total"] = total.into();
    list.push(trash);
    json!({ "places": list, "trashCount": count })
}
