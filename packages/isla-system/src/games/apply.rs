//! `gamesSet`'s writes and `gamesSettings`' read: `isla/games.json`, then
//! MangoHud's files, each atomically (a fresh temp file renamed over it, so
//! MangoHud's inotify reloads a running game); a hand-written file kept as
//! `.bak`; Isla's own files no longer wanted deleted, nothing else touched.

use std::fs::OpenOptions;
use std::io::{self, Read, Write};
use std::os::unix::fs::OpenOptionsExt;
use std::path::Path;

use serde_json::Value;

use super::render::{self, HEADER};
use super::settings::Settings;

/// games.json above this is not Isla's.
const MAX_SETTINGS: u64 = 1024 * 1024;

/// What one `gamesSet` wrote, deleted and kept aside, by file name.
#[derive(Debug, Default, PartialEq)]
pub struct Applied {
    pub files: Vec<String>,
    pub removed: Vec<String>,
    pub backed_up: Vec<String>,
}

/// `name` in `dir` written through `.name.isla-tmp`: a stale temp (or a
/// link planted there) goes first, then O_EXCL|O_NOFOLLOW makes it new.
pub fn write_atomic(dir: &Path, name: &str, text: &[u8]) -> io::Result<()> {
    let tmp = dir.join(format!(".{name}.isla-tmp"));
    match std::fs::remove_file(&tmp) {
        Err(error) if error.kind() != io::ErrorKind::NotFound => return Err(error),
        _ => {}
    }
    let mut options = OpenOptions::new();
    options.write(true).create_new(true).mode(0o644).custom_flags(libc::O_NOFOLLOW | libc::O_CLOEXEC);
    let written = options.open(&tmp).and_then(|mut file| file.write_all(text).and_then(|()| file.sync_all()));
    let renamed = written.and_then(|()| std::fs::rename(&tmp, dir.join(name)));
    if renamed.is_err() {
        let _ = std::fs::remove_file(&tmp);
    }
    renamed
}

/// Whether `path` is a regular file (never a link) whose first line is
/// exactly the header.
pub fn is_isla(path: &Path) -> bool {
    let open = OpenOptions::new().read(true).custom_flags(libc::O_NOFOLLOW | libc::O_NONBLOCK).open(path);
    let Ok(file) = open else { return false };
    if !file.metadata().is_ok_and(|meta| meta.is_file()) {
        return false;
    }
    let mut head = Vec::with_capacity(HEADER.len() + 2);
    if file.take(HEADER.len() as u64 + 2).read_to_end(&mut head).is_err() {
        return false;
    }
    let line = head.split(|&b| b == b'\n').next().unwrap_or_default();
    line == HEADER.as_bytes()
}

/// The settings in `<config>/isla/games.json`; the defaults when it is
/// missing or not valid settings (logged).
pub fn load(config: &Path) -> Settings {
    let path = config.join("isla/games.json");
    let mut text = Vec::new();
    let read = std::fs::File::open(&path).and_then(|file| file.take(MAX_SETTINGS).read_to_end(&mut text));
    match read {
        Err(error) if error.kind() == io::ErrorKind::NotFound => return Settings::default(),
        Err(error) => eprintln!("isla-system: games: {}: {error}", path.display()),
        Ok(_) => match serde_json::from_slice::<Value>(&text)
            .map_err(|e| e.to_string())
            .and_then(|v| Settings::parse(&v))
        {
            Ok(settings) => return settings,
            Err(error) => eprintln!("isla-system: games: {}: {error}", path.display()),
        },
    }
    Settings::default()
}

/// Moves a hand-written `name` aside to `name.bak` unless a .bak exists;
/// true when it did. A link or an Isla file is left to the rename.
fn back_up(dir: &Path, name: &str) -> io::Result<bool> {
    let path = dir.join(name);
    let Ok(meta) = std::fs::symlink_metadata(&path) else { return Ok(false) };
    if !meta.is_file() || is_isla(&path) {
        return Ok(false);
    }
    let bak = dir.join(format!("{name}.bak"));
    if std::fs::symlink_metadata(&bak).is_ok() {
        return Ok(false);
    }
    std::fs::rename(&path, &bak).map(|()| true)
}

/// Deletes the Isla files in `dir` not in `keep`; their names, sorted.
fn sweep(dir: &Path, keep: &[String]) -> io::Result<Vec<String>> {
    let mut removed = Vec::new();
    for entry in std::fs::read_dir(dir)?.flatten() {
        let Ok(name) = entry.file_name().into_string() else { continue };
        if !keep.contains(&name) && is_isla(&entry.path()) {
            std::fs::remove_file(entry.path())?;
            removed.push(name);
        }
    }
    removed.sort();
    Ok(removed)
}

/// Persists `settings` under `<config>/isla`, then renders MangoHud's
/// files into `<config>/MangoHud`.
pub fn apply(config: &Path, settings: &Settings) -> io::Result<Applied> {
    let isla = config.join("isla");
    std::fs::create_dir_all(&isla)?;
    let json = serde_json::to_vec_pretty(&settings.to_json()).map_err(io::Error::other)?;
    write_atomic(&isla, "games.json", &json)?;
    let dir = config.join("MangoHud");
    std::fs::create_dir_all(&dir)?;
    let mut applied = Applied::default();
    for (name, text) in render::files(settings) {
        if back_up(&dir, &name)? {
            applied.backed_up.push(format!("{name}.bak"));
        }
        write_atomic(&dir, &name, text.as_bytes())?;
        applied.files.push(name);
    }
    applied.removed = sweep(&dir, &applied.files)?;
    Ok(applied)
}
