// The Desk's inline rename: which entry is being renamed, and committing or cancelling the edit.
import QtQuick
import qs.apps.files
import qs.apps.files.browser

QtObject {
    id: root

    required property FolderModel folder
    required property DeskSelection selection
    required property DeskHistory history

    // The path whose name is being edited, "" when none.
    property string path: ""
    // The folder changed while a name was being edited: reload after.
    property bool stale: false

    signal toast(string text)
    // The edit is over; the keyboard goes back to the listing.
    signal finished

    // Renames the only selected entry, else the one under the cursor; not
    // in the Trash, in Drive or in a packed backup.
    function start() {
        if (folder.isTrash || Files.drive.isReadOnly(folder.path))
            return;
        const entries = selection.entries();
        const e = entries.length === 1 ? entries[0] : folder.entries[selection.current];
        if (e)
            path = e.path;
    }

    function commit(target, name) {
        path = "";
        // The reply reloads the folder anyway.
        stale = false;
        finished();
        Files.request("rename", {
            "path": target,
            "name": name
        }, (ok, result) => {
            if (!ok) {
                root.toast(String(result));
                return;
            }
            root.history.reloadSelecting([result.path], false);
            // A renamed bookmark leaves the sidebar.
            Files.refreshPlaces();
        });
    }

    function cancel() {
        path = "";
        if (stale) {
            stale = false;
            history.refresh();
        }
        finished();
    }
}
