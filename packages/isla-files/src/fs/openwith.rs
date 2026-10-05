//! Open with: desktop entries, `mimeapps.list` defaults and associations,
//! `mimeinfo.cache`, Exec field codes, and launching apps in their own
//! systemd scope so they outlive the island.

use std::collections::HashMap;
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

use anyhow::{Result, anyhow, bail};
use serde_json::{Value, json};

use super::sys;

#[derive(Debug, Clone, Default)]
pub struct App {
    pub name: String,
    pub icon: String,
    pub exec: String,
    pub mime: Vec<String>,
    pub no_display: bool,
    pub hidden: bool,
}

/// Unescapes a desktop-entry string value (`\s \n \t \r \\`).
fn unescape_value(raw: &str) -> String {
    let mut out = String::with_capacity(raw.len());
    let mut chars = raw.chars();
    while let Some(c) = chars.next() {
        if c != '\\' {
            out.push(c);
            continue;
        }
        match chars.next() {
            Some('s') => out.push(' '),
            Some('n') => out.push('\n'),
            Some('t') => out.push('\t'),
            Some('r') => out.push('\r'),
            Some('\\') => out.push('\\'),
            // Other escapes (`\;`, `\"`) belong to the next layer: keep them.
            Some(other) => {
                out.push('\\');
                out.push(other);
            }
            None => out.push('\\'),
        }
    }
    out
}

/// Parses the `[Desktop Entry]` group of an application entry.
pub fn parse_desktop(text: &str) -> Option<App> {
    let mut app = App::default();
    let mut in_group = false;
    let mut kind = String::new();
    for line in text.lines() {
        let line = line.trim();
        if line.starts_with('[') {
            in_group = line == "[Desktop Entry]";
            continue;
        }
        if !in_group || line.starts_with('#') {
            continue;
        }
        let Some((key, value)) = line.split_once('=') else { continue };
        let value = value.trim();
        match key.trim() {
            "Type" => kind = value.to_owned(),
            "Name" => app.name = unescape_value(value),
            "Icon" => app.icon = unescape_value(value),
            "Exec" => app.exec = unescape_value(value),
            "MimeType" => app.mime = value.split(';').filter(|m| !m.is_empty()).map(str::to_owned).collect(),
            "NoDisplay" => app.no_display = value == "true",
            "Hidden" => app.hidden = value == "true",
            _ => {}
        }
    }
    (kind == "Application" && !app.exec.is_empty()).then_some(app)
}

fn application_dirs() -> Vec<PathBuf> {
    let mut dirs = vec![sys::data_home().join("applications")];
    dirs.extend(sys::data_dirs().into_iter().map(|d| d.join("applications")));
    dirs
}

fn scan(dir: &Path, prefix: &str, apps: &mut HashMap<String, App>, order: &mut Vec<String>) {
    let Ok(entries) = std::fs::read_dir(dir) else { return };
    for entry in entries.flatten() {
        let Some(name) = entry.file_name().to_str().map(str::to_owned) else { continue };
        let path = entry.path();
        if path.is_dir() {
            scan(&path, &format!("{prefix}{name}-"), apps, order);
            continue;
        }
        let Some(stem) = name.strip_suffix(".desktop") else { continue };
        let id = format!("{prefix}{stem}.desktop");
        // Earlier directories win, as the spec says.
        if apps.contains_key(&id) {
            continue;
        }
        let Ok(text) = std::fs::read_to_string(&path) else { continue };
        if let Some(app) = parse_desktop(&text) {
            order.push(id.clone());
            apps.insert(id, app);
        }
    }
}

/// Every installed application by desktop id, plus discovery order.
pub fn all_apps() -> (HashMap<String, App>, Vec<String>) {
    let mut apps = HashMap::new();
    let mut order = Vec::new();
    for dir in application_dirs() {
        scan(&dir, "", &mut apps, &mut order);
    }
    (apps, order)
}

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

/// The `apps` reply for `path`.
pub fn apps_for(path: &Path) -> Value {
    let (apps, order) = all_apps();
    let assoc = Associations::load();
    let (mime, chain) = mime_chain(path);
    let default = chain.iter().find_map(|m| assoc.default_for(m, &apps));
    let mut ids: Vec<String> = default.iter().cloned().collect();
    for m in &chain {
        for id in assoc.associated(m, &apps, &order) {
            if !ids.contains(&id) {
                ids.push(id);
            }
        }
    }
    let list: Vec<Value> = ids
        .iter()
        .filter_map(|id| {
            let app = &apps[id];
            let is_default = default.as_deref() == Some(id.as_str());
            // Hidden and NoDisplay apps stay out of the list unless they are the default.
            if (app.no_display || app.hidden) && !is_default {
                return None;
            }
            Some(json!({ "id": id, "name": app.name, "icon": app.icon, "default": is_default }))
        })
        .collect();
    json!({ "mime": mime, "apps": list })
}

/// Splits an Exec value into arguments, honoring double quotes and the
/// backslash escapes allowed inside them.
pub fn split_exec(exec: &str) -> Result<Vec<String>> {
    let mut args = Vec::new();
    let mut current = String::new();
    let mut in_arg = false;
    let mut chars = exec.chars();
    while let Some(c) = chars.next() {
        match c {
            '"' => {
                in_arg = true;
                loop {
                    match chars.next() {
                        Some('"') => break,
                        Some('\\') => match chars.next() {
                            Some(e @ ('"' | '`' | '$' | '\\')) => current.push(e),
                            Some(other) => {
                                current.push('\\');
                                current.push(other);
                            }
                            None => bail!("unterminated escape in Exec"),
                        },
                        Some(other) => current.push(other),
                        None => bail!("unterminated quote in Exec"),
                    }
                }
            }
            ' ' | '\t' => {
                if in_arg {
                    args.push(std::mem::take(&mut current));
                    in_arg = false;
                }
            }
            other => {
                current.push(other);
                in_arg = true;
            }
        }
    }
    if in_arg {
        args.push(current);
    }
    Ok(args)
}

/// Expands Exec field codes for `paths`: one command per file for `%f` and
/// `%u`, a single command for `%F` and `%U`, none of the files when the
/// entry takes none. `%i %c %k` and deprecated codes are dropped.
pub fn expand_exec(exec: &str, paths: &[PathBuf]) -> Result<Vec<Vec<String>>> {
    let args = split_exec(exec)?;
    let single = args.iter().any(|a| a.contains("%f") || a.contains("%u"));
    let groups: Vec<&[PathBuf]> =
        if single && paths.len() > 1 { paths.chunks(1).collect() } else { vec![paths] };
    let uri = |p: &PathBuf| crate::thumbs::uri_for(p);
    let file = |p: &PathBuf| p.to_string_lossy().into_owned();
    let mut commands = Vec::new();
    for group in groups {
        let mut argv = Vec::new();
        for arg in &args {
            match arg.as_str() {
                "%F" => argv.extend(group.iter().map(file)),
                "%U" => argv.extend(group.iter().map(uri)),
                "%f" | "%u" if group.is_empty() => {}
                "%i" | "%c" | "%k" | "%d" | "%D" | "%n" | "%N" | "%v" | "%m" => {}
                _ => {
                    let mut out = String::new();
                    let mut chars = arg.chars();
                    while let Some(c) = chars.next() {
                        if c != '%' {
                            out.push(c);
                            continue;
                        }
                        match chars.next() {
                            Some('%') => out.push('%'),
                            Some('f') | Some('F') => {
                                out.push_str(&group.first().map(file).unwrap_or_default())
                            }
                            Some('u') | Some('U') => {
                                out.push_str(&group.first().map(uri).unwrap_or_default())
                            }
                            _ => {}
                        }
                    }
                    argv.push(out);
                }
            }
        }
        if !argv.is_empty() {
            commands.push(argv);
        }
    }
    Ok(commands)
}

/// Whether a systemd user manager runs for us to put apps in scopes.
fn user_manager() -> bool {
    std::env::var_os("XDG_RUNTIME_DIR")
        .map(|dir| Path::new(&dir).join("systemd/private").exists())
        .unwrap_or(false)
}

fn detached(program: &str) -> Command {
    let mut cmd = Command::new(program);
    cmd.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).current_dir(crate::entry::home());
    // SAFETY: setsid is async-signal-safe; it only detaches the child from
    // our session so the island's signals never reach it.
    unsafe {
        cmd.pre_exec(|| {
            libc::setsid();
            Ok(())
        });
    }
    cmd
}

/// Starts `argv` in its own transient scope (or detached when there is no
/// user manager); a thread reaps it.
pub fn launch(argv: &[String]) -> Result<()> {
    let (program, rest) = argv.split_first().ok_or_else(|| anyhow!("empty command"))?;
    let child = if user_manager() {
        detached("systemd-run")
            .args(["--user", "--scope", "--collect", "--quiet", "--"])
            .args(argv)
            .spawn()
            .or_else(|_| detached(program).args(rest).spawn())
    } else {
        detached(program).args(rest).spawn()
    };
    let mut child = child.map_err(|e| anyhow!("cannot start {program}: {}", sys::io_msg(&e)))?;
    std::thread::spawn(move || {
        let _ = child.wait();
    });
    Ok(())
}

/// Opens `paths` with `app` (a desktop id) or each file's default app.
/// Folders only open when an app is named (the island browses them).
pub fn open(paths: &[PathBuf], app: Option<&str>) -> Result<()> {
    let (apps, order) = all_apps();
    let assoc = Associations::load();
    // Group files by the app that opens them, keeping the request order.
    let mut groups: Vec<(Option<String>, Vec<PathBuf>)> = Vec::new();
    for path in paths {
        if std::fs::symlink_metadata(path).is_err() {
            bail!("{} does not exist", path.display());
        }
        let id = match app {
            Some(id) => {
                if !apps.contains_key(id) {
                    bail!("no application {id}");
                }
                Some(id.to_owned())
            }
            None if path.is_dir() => continue,
            None => {
                let (_, chain) = mime_chain(path);
                chain.iter().find_map(|m| assoc.default_for(m, &apps)).or_else(|| {
                    chain.iter().find_map(|m| assoc.associated(m, &apps, &order).into_iter().next())
                })
            }
        };
        match groups.iter_mut().find(|(g, _)| *g == id) {
            Some((_, files)) => files.push(path.clone()),
            None => groups.push((id, vec![path.clone()])),
        }
    }
    for (id, files) in groups {
        match id {
            Some(id) => {
                let app = &apps[&id];
                for argv in expand_exec(&app.exec, &files)? {
                    launch(&argv)?;
                }
                for file in files.iter().filter(|f| f.is_file()) {
                    let exec_name =
                        split_exec(&app.exec).ok().and_then(|a| a.into_iter().next()).unwrap_or_default();
                    if let Err(error) = super::recents::record(file, &app.name, &exec_name) {
                        eprintln!("isla-files: recent files: {error:#}");
                    }
                }
            }
            None => {
                // Nobody claims the type: let xdg-open try its own rules.
                for file in files {
                    launch(&["xdg-open".to_owned(), file.to_string_lossy().into_owned()])?;
                }
            }
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn exec_field_codes() {
        let files = vec![PathBuf::from("/tmp/a b.png"), PathBuf::from("/tmp/c.png")];
        assert_eq!(
            expand_exec("loupe %U", &files).unwrap(),
            vec![vec!["loupe", "file:///tmp/a%20b.png", "file:///tmp/c.png"]]
        );
        assert_eq!(
            expand_exec("gimp-2.10 %f", &files).unwrap(),
            vec![vec!["gimp-2.10", "/tmp/a b.png"], vec!["gimp-2.10", "/tmp/c.png"]]
        );
        assert_eq!(
            expand_exec("\"/opt/my app/run\" --name=\"x \\\"y\\\"\" %F %i %c", &files).unwrap(),
            vec![vec!["/opt/my app/run", "--name=x \"y\"", "/tmp/a b.png", "/tmp/c.png"]]
        );
        assert_eq!(
            expand_exec("app --file=%f 100%%", &files[..1]).unwrap(),
            vec![vec!["app", "--file=/tmp/a b.png", "100%"]]
        );
        assert_eq!(expand_exec("app %u", &[]).unwrap(), vec![vec!["app"]]);
        assert_eq!(expand_exec("app", &files).unwrap(), vec![vec!["app"]]);
        assert!(split_exec("app \"open").is_err());
        // Desktop-entry level escapes come first.
        let app = parse_desktop("[Desktop Entry]\nType=Application\nName=A\nExec=a\\sb %F\n").unwrap();
        assert_eq!(app.exec, "a b %F");
    }

    #[test]
    fn desktop_entries() {
        let text = "[Desktop Entry]\nType=Application\nName=Viewer\nName[de]=Betrachter\nIcon=viewer\n\
                    Exec=viewer %U\nMimeType=image/png;image/jpeg;\nNoDisplay=true\n\n[Desktop Action new]\nName=Other\n";
        let app = parse_desktop(text).unwrap();
        assert_eq!(app.name, "Viewer");
        assert_eq!(app.mime, vec!["image/png", "image/jpeg"]);
        assert!(app.no_display);
        assert!(parse_desktop("[Desktop Entry]\nType=Link\nExec=x\n").is_none());
    }

    #[test]
    fn mimeapps_lookup() {
        let user = "[Default Applications]\nimage/png=missing.desktop;viewer.desktop;\n\
                    [Added Associations]\nimage/png=editor.desktop;\n\
                    [Removed Associations]\nimage/png=paint.desktop;\n";
        let system = "[Default Applications]\nimage/png=paint.desktop\ntext/plain=editor.desktop\n";
        let cache = "[MIME Cache]\nimage/png=paint.desktop;other.desktop;\n";
        let parsed = parse_mimeapps(user);
        assert_eq!(parsed.defaults["image/png"], vec!["missing.desktop", "viewer.desktop"]);
        assert_eq!(parsed.removed["image/png"], vec!["paint.desktop"]);

        let mut apps = HashMap::new();
        for id in ["viewer.desktop", "editor.desktop", "paint.desktop", "other.desktop", "late.desktop"] {
            let mime = if id == "late.desktop" { vec!["image/png".to_owned()] } else { vec![] };
            apps.insert(id.to_owned(), App { mime, ..App::default() });
        }
        let order: Vec<String> = ["late.desktop"].iter().map(|s| s.to_string()).collect();
        let assoc = Associations::from_texts(&[user, system], &[cache]);
        assert_eq!(assoc.default_for("image/png", &apps).as_deref(), Some("viewer.desktop"));
        assert_eq!(assoc.default_for("text/plain", &apps).as_deref(), Some("editor.desktop"));
        assert_eq!(
            assoc.associated("image/png", &apps, &order),
            vec!["editor.desktop", "other.desktop", "late.desktop"]
        );

        // No default anywhere: the first association.
        let assoc = Associations::from_texts(&[], &[cache]);
        assert_eq!(assoc.default_for("image/png", &apps).as_deref(), Some("paint.desktop"));
    }

    #[test]
    fn text_falls_back_to_plain() {
        let (mime, chain) = mime_chain(Path::new("/nonexistent/main.rs"));
        assert_eq!(mime, "text/rust");
        assert_eq!(chain, vec!["text/rust", "text/plain"]);
        let (_, chain) = mime_chain(Path::new("/nonexistent/a.png"));
        assert_eq!(chain, vec!["image/png"]);
    }
}
