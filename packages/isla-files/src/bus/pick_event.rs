//! The `pick` event's fields (PROTOCOL.md): what the island needs to show a
//! file dialog for one portal request.

use std::path::Path;

use serde_json::{Value, json};

use super::options::{Filter, Mode, Options, byte_path};

fn filter_json((name, rules): &Filter) -> Value {
    let pick = |kind: u32| -> Vec<&str> {
        rules.iter().filter(|(k, _)| *k == kind).map(|(_, p)| p.as_str()).collect()
    };
    json!({ "name": name, "globs": pick(0), "mimes": pick(1) })
}

/// The `pick` event's fields for a request (PROTOCOL.md).
pub(super) fn pick_fields(
    mode: Mode,
    app_id: &str,
    title: &str,
    options: &Options,
    filters: &[Filter],
) -> Value {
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

#[cfg(test)]
mod tests {
    use super::*;
    use crate::bus::options::filter_list;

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
}
