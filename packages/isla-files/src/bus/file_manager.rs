//! `org.freedesktop.FileManager1`: other apps' "Show in folder" calls
//! become `show` events for the island.

use serde_json::json;
use zbus::interface;

use super::uri::uris_to_paths;

pub(super) struct FileManager;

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
