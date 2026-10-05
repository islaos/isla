//! `org.freedesktop.impl.portal.FileChooser`: every app's file dialog
//! becomes a `pick` event; the method call waits for the island's answer.

use serde_json::json;
use zbus::interface;
use zbus::zvariant::OwnedObjectPath;

use super::options::{Mode, Options, Results, filter_list};
use super::pick_event::pick_fields;
use super::picks::{self, Answer, Request};

/// Portal responses: the user chose, cancelled, or the request ended
/// another way (the app closed it, the island went away).
const RESPONSE_OK: u32 = 0;
const RESPONSE_CANCELLED: u32 = 1;
const RESPONSE_OTHER: u32 = 2;

pub(super) struct FileChooser;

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
    let receiver = picks::register(id);
    let server = conn.object_server();
    let exported = server.at(&handle, Request { pick: id }).await.unwrap_or(false);

    let mut fields = pick_fields(mode, app_id, title, &options, &filters);
    fields["pick"] = json!(id);
    crate::proto::event("pick", fields);

    // A closed channel means the island is gone (the process is exiting).
    let answer = receiver.recv().await.unwrap_or(Answer::Closed);
    picks::forget(id);
    if exported {
        let _ = server.remove::<Request, _>(&handle).await;
    }
    match answer {
        Answer::Chosen(paths, filter) => {
            (RESPONSE_OK, super::results::chosen(mode, &paths, filter, &filters, &options))
        }
        Answer::Cancelled => (RESPONSE_CANCELLED, Results::default()),
        Answer::Closed => (RESPONSE_OTHER, Results::default()),
    }
}
