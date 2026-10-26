//! One Workshop item of a content dir: its dir and project.json opened
//! without following symlinks, its video `file` walked part by part from
//! the item's fd, and the reply entry with `playable` or the reason why not.

use std::io::Read;
use std::os::fd::OwnedFd;

use serde_json::{Value, json};

use super::fd::{self, Errno};
use super::project::{self, Project};

/// A video's cap.
const MAX_VIDEO: u64 = 1024 * 1024 * 1024;

/// Where an item lives: its content dir (fd and path) and its library.
pub struct Place<'a> {
    pub content: &'a OwnedFd,
    pub content_path: &'a str,
    pub library: &'a str,
}

/// What a check found: the project (when read) and the playable file.
#[derive(Default)]
struct Found {
    project: Project,
    file: String,
    size: u64,
}

/// The reply entry of item `id`.
pub fn entry(place: &Place, id: &str) -> Value {
    let mut found = Found::default();
    let reason = check(place, id, &mut found).err().unwrap_or("");
    let playable = reason.is_empty();
    let Found { project, file, size } = found;
    let path = if playable { format!("{}/./{id}/{file}", place.content_path) } else { String::new() };
    json!({
        "id": id,
        "title": if project.title.is_empty() { id.to_string() } else { project.title },
        "type": project.kind,
        "tags": project.tags,
        "rating": project.rating,
        "library": place.library,
        "file": file,
        "size": size,
        "path": path,
        "playable": playable,
        "reason": reason,
    })
}

/// Why `name` under `dir` failed to open: `link` for a symlink, else `other`.
fn why(dir: &OwnedFd, name: &str, errno: Errno, other: &'static str) -> &'static str {
    let link = errno == libc::ELOOP || (errno == libc::ENOTDIR && fd::is_link(dir, name));
    if link { "link" } else { other }
}

/// Fills `found` as far as the item goes; the reason it is not playable.
fn check(place: &Place, id: &str, found: &mut Found) -> Result<(), &'static str> {
    let dir = fd::open_at(place.content, id, fd::SUBDIR)
        .map_err(|errno| why(place.content, id, errno, "noProject"))?;
    let opened = fd::open_at(&dir, "project.json", fd::FILE)
        .map_err(|errno| why(&dir, "project.json", errno, "noProject"))?;
    let (file, _) = fd::regular(opened).ok_or("badJson")?;
    let mut bytes = Vec::new();
    file.take(project::MAX_SIZE as u64 + 1).read_to_end(&mut bytes).map_err(|_| "noProject")?;
    if bytes.len() > project::MAX_SIZE {
        return Err("projectTooLarge");
    }
    found.project = project::parse(&bytes).ok_or("badJson")?;
    if found.project.kind != "video" {
        return Err(project::type_reason(&found.project.kind));
    }
    let name = found.project.file.as_deref().ok_or("badFile")?;
    let parts = project::parts(name).ok_or("badFile")?;
    found.file = name.to_string();
    found.size = video(&dir, &parts)?;
    Ok(())
}

/// Walks `parts` from the item's fd: every directory and the file opened
/// with O_NOFOLLOW; the file a regular mp4, webm or mkv of at most 1 GiB.
fn video(item: &OwnedFd, parts: &[&str]) -> Result<u64, &'static str> {
    let (last, dirs) = parts.split_last().ok_or("badFile")?;
    let mut held: Option<OwnedFd> = None;
    for part in dirs {
        let from = held.as_ref().unwrap_or(item);
        let next =
            fd::open_at(from, part, fd::SUBDIR).map_err(|errno| why(from, part, errno, "missingFile"))?;
        held = Some(next);
    }
    if !project::video_name(last) {
        return Err("notVideo");
    }
    let from = held.as_ref().unwrap_or(item);
    let opened = fd::open_at(from, last, fd::FILE).map_err(|errno| why(from, last, errno, "missingFile"))?;
    let (_, size) = fd::regular(opened).ok_or("notVideo")?;
    if size > MAX_VIDEO { Err("tooLarge") } else { Ok(size) }
}
