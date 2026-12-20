//! The Steam games running now, from a /proc tree (a fake one in tests):
//! Steam starts each game under a `reaper` whose arguments hold
//! `SteamLaunch` and `AppId=<n>`; among its descendants the game is the
//! largest Wine process that is not a helper, else the largest native one
//! whose exe lies in the game's folder.

mod procfs;

use std::collections::HashMap;
use std::path::Path;

use serde_json::{Value, json};

use super::library::App;
use super::wine;
use procfs::{Stat, descendants, exe_link, mangohud, read, reaper_appid, stat};

/// One running game, as the `gamesRunning` event lists it.
#[derive(Clone, Debug, PartialEq)]
pub struct Game {
    pub appid: String,
    pub name: String,
    pub exe: String,
    pub wine: bool,
    pub pid: u32,
    pub mangohud: bool,
}

impl Game {
    pub fn to_json(&self) -> Value {
        json!({ "appid": self.appid, "name": self.name, "exe": self.exe, "wine": self.wine,
                "pid": self.pid, "mangohud": self.mangohud })
    }
}

/// The exe name (`wine`, name) of a descendant that may be the game.
fn candidate(proc: &Path, pid: u32, stat: &Stat, dir: Option<&Path>) -> Option<(bool, String)> {
    let exe = exe_link(proc, pid);
    let preloader = exe
        .as_ref()
        .and_then(|p| p.file_name())
        .and_then(|n| n.to_str())
        .is_some_and(|n| n.ends_with("wine-preloader") || n.ends_with("wine64-preloader"));
    if preloader || stat.comm.to_ascii_lowercase().ends_with(".exe") {
        let cmdline = read(proc, pid, "cmdline");
        let full = wine::exe_name(&stat.comm, &cmdline, true)?;
        return (!wine::helper(&full))
            .then(|| (true, wine::exe_name(&stat.comm, &cmdline, false).unwrap_or(full)));
    }
    let exe = exe?;
    let inside = dir.is_some_and(|dir| exe.starts_with(dir));
    let name = exe.file_name()?.to_str()?.to_string();
    (inside && !wine::helper(&name)).then_some((false, name))
}

/// The game below one reaper: Wine first, then native, largest RSS.
fn pick(
    proc: &Path,
    stats: &HashMap<u32, Stat>,
    pids: &[u32],
    dir: Option<&Path>,
) -> Option<(u32, bool, String)> {
    let mut best: Option<(bool, u64, u32, String)> = None;
    for &pid in pids {
        let Some(stat) = stats.get(&pid) else { continue };
        let Some((wine, name)) = candidate(proc, pid, stat, dir) else { continue };
        if best.as_ref().is_none_or(|b| (wine, stat.rss) > (b.0, b.1)) {
            best = Some((wine, stat.rss, pid, name));
        }
    }
    best.map(|(wine, _, pid, name)| (pid, wine, name))
}

/// The games under every Steam reaper in `proc`, by pid; `lookup` gives
/// an appid's name and folder when Steam knows it.
pub fn scan(proc: &Path, lookup: &mut dyn FnMut(&str) -> Option<App>) -> Vec<Game> {
    let Ok(entries) = std::fs::read_dir(proc) else { return Vec::new() };
    let pids: Vec<u32> = entries.flatten().filter_map(|e| e.file_name().to_str()?.parse().ok()).collect();
    let stats: HashMap<u32, Stat> = pids.iter().filter_map(|&pid| Some((pid, stat(proc, pid)?))).collect();
    let mut children: HashMap<u32, Vec<u32>> = HashMap::new();
    for (&pid, stat) in &stats {
        children.entry(stat.ppid).or_default().push(pid);
    }
    let mut reapers: Vec<(u32, String)> = stats
        .iter()
        .filter(|(_, stat)| stat.comm == "reaper")
        .filter_map(|(&pid, _)| Some((pid, reaper_appid(&read(proc, pid, "cmdline"))?)))
        .collect();
    reapers.sort();
    let mut out = Vec::new();
    for (reaper, appid) in reapers {
        let app = lookup(&appid);
        let below = descendants(&children, reaper);
        let Some((pid, wine, exe)) = pick(proc, &stats, &below, app.as_ref().map(|a| a.dir.as_path())) else {
            continue;
        };
        let name = app.map_or_else(|| exe.clone(), |app| app.name);
        out.push(Game { appid, name, exe, wine, pid, mangohud: mangohud(proc, pid) });
    }
    out.sort_by_key(|game| game.pid);
    out
}
