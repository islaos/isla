//! Desktop entries: parsing the `[Desktop Entry]` group and discovering
//! every installed application under the XDG `applications` directories.

use std::collections::HashMap;
use std::path::{Path, PathBuf};

use super::super::sys;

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

pub(super) fn application_dirs() -> Vec<PathBuf> {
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
