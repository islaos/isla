//! Reading a /proc tree: stat facts, the reaper's appid, descendants and
//! the MangoHud map check.

use std::collections::HashMap;
use std::io::{BufRead, BufReader};
use std::path::{Path, PathBuf};

/// Processes followed below one reaper.
const MAX_DESCENDANTS: usize = 4096;

/// One process's `stat` facts.
#[derive(Debug)]
pub(super) struct Stat {
    pub(super) comm: String,
    pub(super) ppid: u32,
    pub(super) rss: u64,
}

/// `comm`, `ppid` and `rss` (pages) of `<proc>/<pid>/stat`; comm is
/// between the first `(` and the last `)`.
pub(super) fn stat(proc: &Path, pid: u32) -> Option<Stat> {
    let text = std::fs::read(proc.join(pid.to_string()).join("stat")).ok()?;
    let text = String::from_utf8_lossy(&text);
    let (open, close) = (text.find('(')?, text.rfind(')')?);
    let comm = text.get(open + 1..close)?.to_string();
    let rest: Vec<&str> = text[close + 1..].split_whitespace().collect();
    Some(Stat {
        comm,
        ppid: rest.get(1)?.parse().ok()?,
        rss: rest.get(21).and_then(|r| r.parse().ok()).unwrap_or(0),
    })
}

pub(super) fn read(proc: &Path, pid: u32, what: &str) -> Vec<u8> {
    std::fs::read(proc.join(pid.to_string()).join(what)).unwrap_or_default()
}

pub(super) fn exe_link(proc: &Path, pid: u32) -> Option<PathBuf> {
    std::fs::read_link(proc.join(pid.to_string()).join("exe")).ok()
}

/// The appid of a Steam reaper's arguments.
pub(super) fn reaper_appid(cmdline: &[u8]) -> Option<String> {
    let args: Vec<&[u8]> = cmdline.split(|&b| b == 0).collect();
    if !args.contains(&b"SteamLaunch".as_slice()) {
        return None;
    }
    args.iter().find_map(|arg| {
        let id = arg.strip_prefix(b"AppId=")?;
        (!id.is_empty() && id.len() <= 20 && id.iter().all(u8::is_ascii_digit))
            .then(|| String::from_utf8_lossy(id).into_owned())
    })
}

/// Every descendant of `root`, at most MAX_DESCENDANTS.
pub(super) fn descendants(children: &HashMap<u32, Vec<u32>>, root: u32) -> Vec<u32> {
    let mut out = Vec::new();
    let mut next = vec![root];
    while let Some(pid) = next.pop() {
        for &child in children.get(&pid).into_iter().flatten() {
            if out.len() >= MAX_DESCENDANTS {
                return out;
            }
            if child != root && !out.contains(&child) {
                out.push(child);
                next.push(child);
            }
        }
    }
    out
}

/// Whether the process maps a `libMangoHud` library.
pub(super) fn mangohud(proc: &Path, pid: u32) -> bool {
    let Ok(file) = std::fs::File::open(proc.join(pid.to_string()).join("maps")) else { return false };
    BufReader::new(file)
        .split(b'\n')
        .map_while(Result::ok)
        .any(|line| line.rsplit(|&b| b == b'/').next().is_some_and(|base| base.starts_with(b"libMangoHud")))
}
