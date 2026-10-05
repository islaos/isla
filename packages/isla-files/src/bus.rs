//! The core on the session bus: `org.freedesktop.FileManager1` (other apps'
//! "Show in folder") and the xdg-desktop-portal FileChooser backend
//! (`org.freedesktop.impl.portal.FileChooser`, every app's file dialog).
//! Calls become `show` and `pick` events for the island; the island answers
//! picks with `pickAnswer`. PROTOCOL.md, "Desktop integration".
//!
//! Also the two command lines the package's desktop entry and D-Bus
//! activation files run: `isla-files open` and `isla-files wake`.

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::{LazyLock, Mutex, OnceLock};
use std::time::{Duration, Instant};

use anyhow::{Context, Result, anyhow, bail};
use percent_encoding::percent_decode_str;
use serde_json::{Value, json};
use zbus::blocking::Connection;
use zbus::fdo::RequestNameFlags;
use zbus::interface;
use zbus::zvariant::{DeserializeDict, OwnedObjectPath, SerializeDict, Type};

use crate::fs::sys::lock;
use crate::proto::{Handled, Req};

pub const FILE_MANAGER: &str = "org.freedesktop.FileManager1";
const FILE_MANAGER_PATH: &str = "/org/freedesktop/FileManager1";
pub const PORTAL: &str = "org.freedesktop.impl.portal.desktop.isla";
const PORTAL_PATH: &str = "/org/freedesktop/portal/desktop";

/// Portal responses: the user chose, cancelled, or the request ended
/// another way (the app closed it, the island went away).
const RESPONSE_OK: u32 = 0;
const RESPONSE_CANCELLED: u32 = 1;
const RESPONSE_OTHER: u32 = 2;

/// Kept for the life of the process: dropping it would give the names up.
static CONNECTION: OnceLock<Connection> = OnceLock::new();

/// Picks waiting for the island, by id.
static PICKS: LazyLock<Mutex<HashMap<u64, async_channel::Sender<Answer>>>> = LazyLock::new(Default::default);

enum Answer {
    /// Paths in the island's order (empty never happens: that is a cancel)
    /// and the filter it ended on (-1 for none).
    Chosen(Vec<PathBuf>, i64),
    Cancelled,
    /// The app closed the request.
    Closed,
}

/// Takes the names on the session bus. Without a bus (tests, a bare TTY)
/// the core still browses; it just cannot serve other apps.
pub fn start() {
    match serve() {
        Ok(conn) => {
            let _ = CONNECTION.set(conn);
        }
        Err(error) => eprintln!("isla-files: session bus: {error:#}"),
    }
}

fn serve() -> Result<Connection> {
    let conn = zbus::blocking::connection::Builder::session()?
        .serve_at(FILE_MANAGER_PATH, FileManager)?
        .serve_at(PORTAL_PATH, FileChooser)?
        .build()?;
    // Take the names over from a file manager that lets go of them
    // (Nautilus does), else wait in the queue for them.
    for name in [FILE_MANAGER, PORTAL] {
        match conn.request_name_with_flags(name, RequestNameFlags::ReplaceExisting.into()) {
            Ok(reply) => eprintln!("isla-files: {name}: {reply:?}"),
            Err(error) => eprintln!("isla-files: {name}: {error}"),
        }
    }
    Ok(conn)
}

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "pickAnswer" => {
            let result = answer(&req);
            req.finish(result);
        }
        _ => return Err(req),
    }
    Ok(())
}

fn answer(req: &Req) -> Result<Value> {
    let id = req.u64("pick", 0);
    let sender = lock(&PICKS).remove(&id).ok_or_else(|| anyhow!("no pick {id}"))?;
    let filter = req.get("filter").and_then(Value::as_i64).unwrap_or(-1);
    let chosen = match req.get("paths") {
        None => Answer::Cancelled,
        Some(_) => {
            let paths: Vec<PathBuf> = req.strs("paths")?.into_iter().map(PathBuf::from).collect();
            if paths.is_empty() || paths.iter().any(|p| !p.is_absolute()) {
                bail!("a pick answers with absolute paths");
            }
            Answer::Chosen(paths, filter)
        }
    };
    // The method call may have ended meanwhile (its app gave up).
    let _ = sender.try_send(chosen);
    Ok(json!({}))
}

/// `file:///a%20b` to `/a b`; plain absolute paths pass. The trash and
/// recent files map to Files' own places.
pub fn uri_to_path(uri: &str) -> Option<String> {
    if uri.starts_with('/') {
        return Some(uri.to_owned());
    }
    let (scheme, rest) = uri.split_once(':')?;
    match scheme {
        "file" => {
            // file:///p and file://localhost/p.
            let rest = rest.strip_prefix("//")?;
            let path = &rest[rest.find('/')?..];
            Some(percent_decode_str(path).decode_utf8_lossy().into_owned())
        }
        "trash" => Some("trash:".into()),
        "recent" => Some("recent:".into()),
        _ => None,
    }
}

fn uris_to_paths(uris: &[String]) -> Vec<String> {
    uris.iter().filter_map(|u| uri_to_path(u.trim())).collect()
}

struct FileManager;

#[interface(name = "org.freedesktop.FileManager1")]
impl FileManager {
    fn show_folders(&self, uris: Vec<String>, _startup_id: &str) {
        show("folders", &uris);
    }

    fn show_items(&self, uris: Vec<String>, _startup_id: &str) {
        show("items", &uris);
    }

    fn show_item_properties(&self, uris: Vec<String>, _startup_id: &str) {
        show("properties", &uris);
    }
}

fn show(how: &str, uris: &[String]) {
    crate::proto::event("show", json!({ "how": how, "paths": uris_to_paths(uris) }));
}

/// One `(name, [(kind, pattern)])` filter: kind 0 is a glob, 1 a MIME type.
type Filter = (String, Vec<(u32, String)>);
/// `(id, label, [(choice id, label)], initial)`; an empty list is a
/// checkbox ("true"/"false").
type Choice = (String, String, Vec<(String, String)>, String);

/// Every option OpenFile, SaveFile and SaveFiles take; each ignores the
/// ones that are not its own.
#[derive(DeserializeDict, Type, Debug, Default)]
#[zvariant(signature = "dict")]
struct Options {
    accept_label: Option<String>,
    multiple: Option<bool>,
    directory: Option<bool>,
    filters: Option<Vec<Filter>>,
    current_filter: Option<Filter>,
    choices: Option<Vec<Choice>>,
    current_name: Option<String>,
    current_folder: Option<Vec<u8>>,
    current_file: Option<Vec<u8>>,
    files: Option<Vec<Vec<u8>>>,
}

#[derive(SerializeDict, Type, Debug, Default)]
#[zvariant(signature = "dict")]
struct Results {
    uris: Option<Vec<String>>,
    choices: Option<Vec<(String, String)>>,
    current_filter: Option<Filter>,
}

#[derive(Clone, Copy, PartialEq)]
enum Mode {
    Open,
    Save,
    SaveFiles,
}

impl Mode {
    fn name(self) -> &'static str {
        match self {
            Mode::Open => "open",
            Mode::Save => "save",
            Mode::SaveFiles => "saveFiles",
        }
    }
}

/// A NUL-terminated byte path from the portal, as a string ("" for none).
fn byte_path(bytes: &Option<Vec<u8>>) -> String {
    let Some(bytes) = bytes else { return String::new() };
    let end = bytes.iter().position(|&b| b == 0).unwrap_or(bytes.len());
    String::from_utf8_lossy(&bytes[..end]).into_owned()
}

fn filter_json((name, rules): &Filter) -> Value {
    let pick = |kind: u32| -> Vec<&str> {
        rules.iter().filter(|(k, _)| *k == kind).map(|(_, p)| p.as_str()).collect()
    };
    json!({ "name": name, "globs": pick(0), "mimes": pick(1) })
}

/// The filters to offer: the app's, plus its current filter when that is
/// not one of them (the portal allows it).
fn filter_list(options: &Options) -> Vec<Filter> {
    let mut filters = options.filters.clone().unwrap_or_default();
    if let Some(current) = &options.current_filter
        && !filters.contains(current)
    {
        filters.push(current.clone());
    }
    filters
}

/// The `pick` event's fields for a request (PROTOCOL.md).
fn pick_fields(mode: Mode, app_id: &str, title: &str, options: &Options, filters: &[Filter]) -> Value {
    // The app's current filter, else the first, as GTK's dialog does.
    let filter = match &options.current_filter {
        Some(current) => filters.iter().position(|f| f == current).map_or(-1, |i| i as i64),
        None if !filters.is_empty() => 0,
        None => -1,
    };
    let mut folder = byte_path(&options.current_folder);
    let mut name = options.current_name.clone().unwrap_or_default();
    // SaveFile with an existing file: its folder and name.
    let file = byte_path(&options.current_file);
    if mode == Mode::Save && !file.is_empty() {
        let path = Path::new(&file);
        if let Some(parent) = path.parent() {
            folder = parent.to_string_lossy().into_owned();
        }
        if let Some(base) = path.file_name() {
            name = base.to_string_lossy().into_owned();
        }
    }
    let files: Vec<String> =
        options.files.iter().flatten().map(|bytes| byte_path(&Some(bytes.clone()))).collect();
    json!({
        "mode": mode.name(),
        "title": title,
        "acceptLabel": options.accept_label.clone().unwrap_or_default(),
        "appId": app_id,
        "multiple": mode == Mode::Open && options.multiple.unwrap_or(false),
        "directory": mode == Mode::Open && options.directory.unwrap_or(false),
        "filters": filters.iter().map(filter_json).collect::<Vec<_>>(),
        "filter": filter,
        "folder": folder,
        "name": name,
        "files": files,
    })
}

/// The URIs a pick answers with. SaveFiles gets the chosen folder and
/// makes each name unique in it, as the portal allows.
fn result_uris(mode: Mode, paths: &[PathBuf], options: &Options) -> Vec<String> {
    if mode != Mode::SaveFiles {
        return paths.iter().map(|p| crate::thumbs::uri_for(p)).collect();
    }
    let folder = &paths[0];
    let mut taken: Vec<PathBuf> = Vec::new();
    let mut uris = Vec::new();
    for bytes in options.files.iter().flatten() {
        let name = byte_path(&Some(bytes.clone()));
        let name = Path::new(&name).file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or(name);
        let mut target = folder.join(&name);
        let mut step = 1;
        while target.symlink_metadata().is_ok() || taken.contains(&target) {
            target = folder.join(crate::fs::names::keep_both_name(&name, false, step));
            step += 1;
        }
        uris.push(crate::thumbs::uri_for(&target));
        taken.push(target);
    }
    uris
}

struct FileChooser;

#[interface(name = "org.freedesktop.impl.portal.FileChooser")]
impl FileChooser {
    #[zbus(out_args("response", "results"))]
    async fn open_file(
        &self,
        #[zbus(connection)] conn: &zbus::Connection,
        handle: OwnedObjectPath,
        app_id: String,
        _parent_window: String,
        title: String,
        options: Options,
    ) -> (u32, Results) {
        pick(conn, Mode::Open, handle, &app_id, &title, options).await
    }

    #[zbus(out_args("response", "results"))]
    async fn save_file(
        &self,
        #[zbus(connection)] conn: &zbus::Connection,
        handle: OwnedObjectPath,
        app_id: String,
        _parent_window: String,
        title: String,
        options: Options,
    ) -> (u32, Results) {
        pick(conn, Mode::Save, handle, &app_id, &title, options).await
    }

    #[zbus(out_args("response", "results"))]
    async fn save_files(
        &self,
        #[zbus(connection)] conn: &zbus::Connection,
        handle: OwnedObjectPath,
        app_id: String,
        _parent_window: String,
        title: String,
        options: Options,
    ) -> (u32, Results) {
        pick(conn, Mode::SaveFiles, handle, &app_id, &title, options).await
    }
}

/// The request object the portal frontend closes when the app gives up.
struct Request {
    pick: u64,
}

#[interface(name = "org.freedesktop.impl.portal.Request")]
impl Request {
    fn close(&self) {
        if let Some(sender) = lock(&PICKS).remove(&self.pick) {
            let _ = sender.try_send(Answer::Closed);
            crate::proto::event("pickClosed", json!({ "pick": self.pick }));
        }
    }
}

async fn pick(
    conn: &zbus::Connection,
    mode: Mode,
    handle: OwnedObjectPath,
    app_id: &str,
    title: &str,
    options: Options,
) -> (u32, Results) {
    let id = crate::proto::next_id();
    let filters = filter_list(&options);
    let (sender, receiver) = async_channel::bounded(1);
    lock(&PICKS).insert(id, sender);
    let server = conn.object_server();
    let exported = server.at(&handle, Request { pick: id }).await.unwrap_or(false);

    let mut fields = pick_fields(mode, app_id, title, &options, &filters);
    fields["pick"] = json!(id);
    crate::proto::event("pick", fields);

    // A closed channel means the island is gone (the process is exiting).
    let answer = receiver.recv().await.unwrap_or(Answer::Closed);
    lock(&PICKS).remove(&id);
    if exported {
        let _ = server.remove::<Request, _>(&handle).await;
    }
    match answer {
        Answer::Chosen(paths, filter) => {
            let current_filter = usize::try_from(filter).ok().and_then(|i| filters.get(i).cloned());
            // Choices are not shown; their defaults stand.
            let choices = options
                .choices
                .as_ref()
                .map(|list| list.iter().map(|(id, _, _, initial)| (id.clone(), initial.clone())).collect());
            let results =
                Results { uris: Some(result_uris(mode, &paths, &options)), choices, current_filter };
            (RESPONSE_OK, results)
        }
        Answer::Cancelled => (RESPONSE_CANCELLED, Results::default()),
        Answer::Closed => (RESPONSE_OTHER, Results::default()),
    }
}

/// `isla-files open [PATH|URI...]`, the Exec of the package's desktop
/// entry: folders open in Files, files show selected in theirs. No
/// argument opens Files where it was.
pub fn open_cli(args: &[String]) -> Result<()> {
    let conn = Connection::session().context("no session bus")?;
    let proxy = zbus::blocking::Proxy::new(&conn, FILE_MANAGER, FILE_MANAGER_PATH, FILE_MANAGER)?;
    let mut folders = Vec::new();
    let mut items = Vec::new();
    for arg in args {
        let uri = if arg.contains("://") || arg.starts_with("trash:") || arg.starts_with("recent:") {
            arg.clone()
        } else {
            let path = std::path::absolute(arg).with_context(|| format!("bad path {arg}"))?;
            crate::thumbs::uri_for(&path)
        };
        let is_dir = match uri_to_path(&uri) {
            Some(path) if path.starts_with('/') => {
                std::fs::metadata(&path).map(|m| m.is_dir()).unwrap_or(true)
            }
            _ => true,
        };
        if is_dir { folders.push(uri) } else { items.push(uri) }
    }
    if !items.is_empty() {
        proxy.call_method("ShowItems", &(items, ""))?;
    }
    if !folders.is_empty() || args.is_empty() {
        proxy.call_method("ShowFolders", &(folders, ""))?;
    }
    Ok(())
}

/// `isla-files wake NAME`, the Exec of the D-Bus activation files: asks
/// the running island to start the core (which takes NAME), then waits for
/// NAME so the bus sees the activation succeed. The island is reached
/// with `qs -c isla` (plain `qs` when QS_CONFIG_PATH or QS_CONFIG_NAME
/// picks the config); `ISLA_QS`, a whitespace-separated command line like
/// isla-sandbox's `quickshell -p DIR`, replaces it.
pub fn wake(args: &[String]) -> Result<()> {
    let name = args.first().ok_or_else(|| anyhow!("usage: isla-files wake NAME"))?;
    let mut line: Vec<String> = match std::env::var("ISLA_QS") {
        Ok(custom) => custom.split_whitespace().map(str::to_owned).collect(),
        Err(_)
            if std::env::var_os("QS_CONFIG_PATH").is_some()
                || std::env::var_os("QS_CONFIG_NAME").is_some() =>
        {
            vec!["qs".into()]
        }
        Err(_) => vec!["qs".into(), "-c".into(), "isla".into()],
    };
    if line.is_empty() {
        bail!("ISLA_QS is empty");
    }
    let qs = line.remove(0);
    let status = std::process::Command::new(&qs)
        .args(&line)
        .args(["ipc", "call", "isla", "startFiles"])
        .status()
        .with_context(|| format!("running {qs}"))?;
    if !status.success() {
        bail!("{qs} ipc call isla startFiles: {status}");
    }
    let conn = Connection::session().context("no session bus")?;
    let dbus = zbus::blocking::fdo::DBusProxy::new(&conn)?;
    let deadline = Instant::now() + Duration::from_secs(20);
    let bus_name = zbus::names::BusName::try_from(name.as_str())?;
    while Instant::now() < deadline {
        if dbus.name_has_owner(bus_name.clone())? {
            return Ok(());
        }
        std::thread::sleep(Duration::from_millis(100));
    }
    bail!("{name} did not appear")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn uris_become_paths() {
        assert_eq!(uri_to_path("file:///home/u/a%20b.txt").as_deref(), Some("/home/u/a b.txt"));
        assert_eq!(uri_to_path("file://localhost/tmp/x").as_deref(), Some("/tmp/x"));
        assert_eq!(uri_to_path("/tmp/y").as_deref(), Some("/tmp/y"));
        assert_eq!(uri_to_path("trash:///").as_deref(), Some("trash:"));
        assert_eq!(uri_to_path("smb://host/share"), None);
    }

    #[test]
    fn pick_fields_from_options() {
        let images: Filter = ("Images".into(), vec![(0, "*.png".into()), (1, "image/*".into())]);
        let all: Filter = ("All".into(), vec![(0, "*".into())]);
        let options = Options {
            multiple: Some(true),
            filters: Some(vec![all.clone(), images.clone()]),
            current_filter: Some(images),
            current_folder: Some(b"/tmp/pics\0".to_vec()),
            ..Default::default()
        };
        let filters = filter_list(&options);
        let fields = pick_fields(Mode::Open, "org.app", "Open", &options, &filters);
        assert_eq!(fields["mode"], "open");
        assert_eq!(fields["multiple"], true);
        assert_eq!(fields["filter"], 1);
        assert_eq!(fields["folder"], "/tmp/pics");
        assert_eq!(fields["filters"][1]["globs"], json!(["*.png"]));
        assert_eq!(fields["filters"][1]["mimes"], json!(["image/*"]));
    }

    #[test]
    fn filter_defaults() {
        let text: Filter = ("Text".into(), vec![(0, "*.txt".into())]);
        let pdf: Filter = ("PDF".into(), vec![(1, "application/pdf".into())]);
        // No current filter: the first one.
        let options = Options { filters: Some(vec![text.clone()]), ..Default::default() };
        assert_eq!(pick_fields(Mode::Open, "", "", &options, &filter_list(&options))["filter"], 0);
        // A current filter outside the list joins it.
        let options = Options { filters: Some(vec![text]), current_filter: Some(pdf), ..Default::default() };
        let filters = filter_list(&options);
        assert_eq!(filters.len(), 2);
        assert_eq!(pick_fields(Mode::Open, "", "", &options, &filters)["filter"], 1);
        // No filters at all: everything.
        let options = Options::default();
        assert_eq!(pick_fields(Mode::Open, "", "", &options, &filter_list(&options))["filter"], -1);
    }

    #[test]
    fn save_with_current_file_takes_its_folder_and_name() {
        let options = Options {
            current_name: Some("ignored.txt".into()),
            current_file: Some(b"/tmp/docs/report.pdf\0".to_vec()),
            ..Default::default()
        };
        let fields = pick_fields(Mode::Save, "", "Save", &options, &[]);
        assert_eq!(fields["folder"], "/tmp/docs");
        assert_eq!(fields["name"], "report.pdf");
        assert_eq!(fields["multiple"], false);
    }

    #[test]
    fn save_files_get_unique_names() {
        let dir = tempfile::tempdir().unwrap();
        std::fs::write(dir.path().join("a.txt"), "").unwrap();
        let options = Options {
            files: Some(vec![b"a.txt\0".to_vec(), b"b.txt\0".to_vec(), b"b.txt\0".to_vec()]),
            ..Default::default()
        };
        let uris = result_uris(Mode::SaveFiles, &[dir.path().to_path_buf()], &options);
        let names: Vec<String> = uris
            .iter()
            .map(|u| Path::new(&uri_to_path(u).unwrap()).file_name().unwrap().to_string_lossy().into())
            .collect();
        assert_eq!(names, ["a (2).txt", "b.txt", "b (2).txt"]);
    }
}
