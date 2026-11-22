//! `gamesLibrary`: the games installed in every Steam library (each
//! readable library's `steamapps/appmanifest_*.acf`), without Proton, the
//! runtimes and the redistributables, each with its executables; and the
//! appid lookup the running games' names come from.

use std::io::Read;
use std::path::{Path, PathBuf};

use serde_json::{Value, json};

use super::exes;
use crate::workshop::library::{roots, state, vdf};

const MAX_GAMES: usize = 2000;
/// Tools Steam installs beside the games, by name prefix.
const TOOLS: [&str; 4] =
    ["Proton", "Steam Linux Runtime", "Steamworks Common Redistributables", "Steamworks Shared"];
const REDIST_APPID: &str = "228980";

/// One installed game from its appmanifest.
#[derive(Clone, Debug, PartialEq)]
pub struct App {
    pub appid: String,
    pub name: String,
    pub dir: PathBuf,
}

/// Steam's tools, never a game.
pub fn tool(app: &App) -> bool {
    app.appid == REDIST_APPID || TOOLS.iter().any(|prefix| app.name.starts_with(prefix))
}

/// The app an appmanifest's text describes: a numeric appid, a name and a
/// plain folder name under `<library>/steamapps/common`.
pub fn manifest(text: &[u8], library: &Path) -> Option<App> {
    let doc = vdf::parse(text)?;
    let Some(vdf::Node::Map(state)) = vdf::get(&doc, "AppState") else { return None };
    let field = |key| match vdf::get(state, key) {
        Some(vdf::Node::Str(value)) => Some(value.as_str()),
        _ => None,
    };
    let appid =
        field("appid").filter(|id| (1..=20).contains(&id.len()) && id.bytes().all(|b| b.is_ascii_digit()))?;
    let dir = field("installdir").filter(|d| !d.is_empty() && !d.contains('/') && *d != "." && *d != "..")?;
    let name = field("name").filter(|n| !n.trim().is_empty()).unwrap_or(dir);
    let dir = library.join("steamapps/common").join(dir);
    Some(App { appid: appid.to_string(), name: name.to_string(), dir })
}

/// The games of one library, in appmanifest name order.
fn apps_in(library: &Path) -> Vec<App> {
    let Ok(entries) = std::fs::read_dir(library.join("steamapps")) else { return Vec::new() };
    let mut names: Vec<String> = entries
        .flatten()
        .filter_map(|entry| entry.file_name().into_string().ok())
        .filter(|name| name.starts_with("appmanifest_") && name.ends_with(".acf"))
        .collect();
    names.sort();
    let read = |name: &String| {
        let file = std::fs::File::open(library.join("steamapps").join(name)).ok()?;
        let mut text = Vec::new();
        file.take(vdf::MAX_SIZE as u64).read_to_end(&mut text).ok()?;
        manifest(&text, library)
    };
    names.iter().filter_map(read).filter(|app| !tool(app)).collect()
}

/// Every game of the readable libraries, one per appid (the first library
/// wins); None without a Steam root or its libraryfolders.vdf.
pub fn apps(root: Option<&Path>) -> Option<Vec<App>> {
    let libraries = root.and_then(roots::libraries)?;
    let mut out: Vec<App> = Vec::new();
    for library in libraries.iter().filter(|library| state(Path::new(&library.path)) == "ok") {
        for app in apps_in(Path::new(&library.path)) {
            if !out.iter().any(|seen| seen.appid == app.appid) {
                out.push(app);
            }
        }
    }
    Some(out)
}

/// The `gamesLibrary` reply: games sorted by name (case folded, then as
/// is), at most 2000, each with its exes.
pub fn list(root: Option<&Path>) -> Value {
    let Some(mut apps) = apps(root) else {
        return json!({ "steam": false, "games": [], "truncated": false });
    };
    apps.sort_by_cached_key(|app| (app.name.to_lowercase(), app.name.clone(), app.appid.clone()));
    let truncated = apps.len() > MAX_GAMES;
    apps.truncate(MAX_GAMES);
    let games: Vec<Value> = apps
        .iter()
        .map(|app| {
            let exes: Vec<Value> = exes::find(&app.dir).iter().map(exes::Exe::to_json).collect();
            json!({ "appid": app.appid, "name": app.name, "dir": app.dir.to_string_lossy(), "exes": exes })
        })
        .collect();
    json!({ "steam": true, "games": games, "truncated": truncated })
}
