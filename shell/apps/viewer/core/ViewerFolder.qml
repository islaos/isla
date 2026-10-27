// Isla Viewer's folder: the pictures and videos beside the file opened, listed once by Isla Files' core in its name order, with the file found among them.
import QtQuick
import qs.apps.files
import "../media.js" as Media

// `load(path)` lists the folder of `path` ("name", folders first, hidden
// files left out, as Isla Files sorts it) and keeps the files the viewer
// opens; `loaded(entries, index)` hands them over with the index of
// `path`. A file the listing does not show (hidden, or made a moment
// ago) is asked with `stat` and put in its place by name. A listing
// answered after a newer load is dropped.
QtObject {
    id: folder

    property int serial: 0

    signal loaded(var entries, int index)

    function load(path) {
        const asked = ++serial;
        Files.start();
        Files.request("list", {
            "path": Files.parentOf(path),
            "hidden": false,
            "sort": {
                "key": "name",
                "desc": false,
                "folders": true
            }
        }, (ok, result) => {
            if (asked !== folder.serial)
                return;
            const entries = ok ? result.entries.filter(e => Media.shows(e)) : [];
            const at = entries.findIndex(e => e.path === path);
            if (at >= 0)
                folder.loaded(entries, at);
            else
                folder.find(asked, path, entries);
        });
    }

    function find(asked, path, entries) {
        Files.request("stat", {
            "path": path
        }, (ok, result) => {
            if (asked !== folder.serial)
                return;
            const entry = ok ? result : Media.stub(path);
            const name = entry.name.toLowerCase();
            let at = entries.findIndex(e => e.name.toLowerCase() > name);
            if (at < 0)
                at = entries.length;
            folder.loaded(entries.slice(0, at).concat([entry], entries.slice(at)), at);
        });
    }

    // A later listing wins; an earlier one still on its way is dropped.
    function cancel() {
        serial++;
    }
}
