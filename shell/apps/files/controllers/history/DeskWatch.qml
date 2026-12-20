// Keeps the Desk's listing fresh: scroll reset on a new listing, reloads on disk and Drive changes.
import QtQuick
import qs.apps.files

// `history` is the DeskHistory it belongs to (folder, scroller, rename,
// watching, refresh, corePath).
QtObject {
    id: root

    required property var history

    // A new listing starts at the top, as the views did when their model
    // was the entries; a reload puts the scroll back after (folderLoaded).
    readonly property Connections listingWatch: Connections {
        target: root.history.folder

        function onEntriesChanged() {
            const scroller = root.history.scroller;
            if (scroller)
                scroller.contentY = scroller.originY;
        }
    }

    // Local folders change through `watch`; a Drive folder's change comes
    // unasked, when the core's background read of a listing it answered
    // from its cache finds it different. Both reload in place.
    readonly property Connections dirWatch: Connections {
        target: Files

        function onDirChanged(path) {
            if (path !== root.history.corePath() || !root.history.watching)
                return;
            // A reload with changes resets the views and would drop the
            // rename field; it waits for the edit to end.
            if (root.history.rename.path !== "")
                root.history.rename.stale = true;
            else
                root.history.refresh();
        }
    }

    // A Drive folder that failed (signed out, offline) reads again once
    // its account answers (after Reconnect, or back online).
    readonly property Connections driveWatch: Connections {
        target: Files

        function onPlacesChanged() {
            const folder = root.history.folder;
            const place = folder.drivePlace;
            if (folder.driveError !== "" && place && place.state === "ok")
                root.history.refresh();
        }
    }
}
