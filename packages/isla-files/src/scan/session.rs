//! Scan sessions: the pages scanned so far, kept as JPEG files in
//! `$XDG_CACHE_HOME/isla/scan/<session>/` until finished or discarded.

use std::collections::HashMap;
use std::path::PathBuf;
use std::sync::{LazyLock, Mutex, MutexGuard, Once};

use anyhow::{Context, Result, anyhow, bail};

use crate::proto::{Req, next_id};

struct Page {
    path: PathBuf,
    dpi: u32,
}

struct Session {
    dir: PathBuf,
    pages: Vec<Page>,
    preview: bool,
}

static SESSIONS: LazyLock<Mutex<HashMap<u64, Session>>> = LazyLock::new(Default::default);

fn cache_root() -> PathBuf {
    std::env::var_os("XDG_CACHE_HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| crate::entry::home().join(".cache"))
        .join("isla/scan")
}

fn sessions() -> MutexGuard<'static, HashMap<u64, Session>> {
    SESSIONS.lock().unwrap_or_else(|e| e.into_inner())
}

pub(super) fn session_id(req: &Req) -> Result<u64> {
    match req.u64("session", 0) {
        0 => Err(anyhow!("missing scan session")),
        id => Ok(id),
    }
}

pub(super) fn discard(id: u64) {
    if let Some(session) = sessions().remove(&id) {
        let _ = std::fs::remove_dir_all(&session.dir);
    }
}

/// The session a scan adds its page to: `requested` when it is a live
/// document session, else a new one. A preview replaces the previous
/// preview, whose image stays readable until now.
pub(super) fn open(requested: u64, preview: bool) -> Result<u64> {
    // Sessions do not outlive the process; whatever an earlier run left
    // behind is garbage.
    static CLEAN: Once = Once::new();
    CLEAN.call_once(|| {
        let _ = std::fs::remove_dir_all(cache_root());
    });

    let mut map = sessions();
    if preview {
        let old: Vec<u64> = map.iter().filter(|(_, s)| s.preview).map(|(id, _)| *id).collect();
        for id in old {
            if let Some(s) = map.remove(&id) {
                let _ = std::fs::remove_dir_all(&s.dir);
            }
        }
    }
    if !preview && requested != 0 {
        match map.get(&requested) {
            Some(s) if !s.preview => Ok(requested),
            _ => bail!("unknown scan session {requested}"),
        }
    } else {
        let id = next_id();
        map.insert(id, Session { dir: cache_root().join(id.to_string()), pages: Vec::new(), preview });
        Ok(id)
    }
}

/// The number the next page of `session` gets.
pub(super) fn next_page(session: u64) -> usize {
    sessions().get(&session).map(|s| s.pages.len() + 1).unwrap_or(1)
}

/// Writes the page into its session and returns its number and path.
pub(super) fn store(session: u64, jpeg: Vec<u8>, dpi: u32) -> Result<(usize, PathBuf)> {
    let mut map = sessions();
    let s = map.get_mut(&session).ok_or_else(|| anyhow!("the scan session was discarded"))?;
    std::fs::create_dir_all(&s.dir).with_context(|| format!("creating {}", s.dir.display()))?;
    let page = s.pages.len() + 1;
    let path = s.dir.join(format!("{page}.jpg"));
    std::fs::write(&path, jpeg).with_context(|| format!("writing {}", path.display()))?;
    s.pages.push(Page { path: path.clone(), dpi });
    Ok((page, path))
}

/// The pages of session `id` with their resolutions.
pub(super) fn pages(id: u64) -> Result<Vec<(PathBuf, u32)>> {
    let map = sessions();
    let s = map.get(&id).ok_or_else(|| anyhow!("unknown scan session {id}"))?;
    Ok(s.pages.iter().map(|p| (p.path.clone(), p.dpi)).collect())
}
