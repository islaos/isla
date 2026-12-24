// The Nix configuration's values over a SettingsFile's adapter: put there on load and after any change, never written to the file.

import QtQuick
import Quickshell.Io

// The island's one mechanism for a setting Nix sets: the adapter holds the
// Nix value, so every reader sees it, a change to it snaps back, and the
// file keeps the value the user had (none, if they never had one), which
// comes back when the option goes.
QtObject {
    id: layer

    // The SettingsFile.
    required property var file
    property bool applying: false
    // The user's own values of the locked keys, as saved.
    property var own: ({})

    // `saved` is the file as parsed, null on a first run.
    function apply(saved) {
        own = saved ?? {};
        hold();
    }

    function hold() {
        applying = true;
        for (const key in file.locked)
            if (JSON.stringify(file.adapter[key]) !== JSON.stringify(file.locked[key]))
                file.adapter[key] = file.locked[key];
        applying = false;
    }

    function write() {
        const out = {};
        for (const key in file.adapter)
            if (key !== "objectName" && typeof file.adapter[key] !== "function")
                out[key] = file.adapter[key];
        for (const key in file.locked) {
            if (key in own)
                out[key] = own[key];
            else
                delete out[key];
        }
        writer.blockWrites = file.blockWrites;
        writer.setText(JSON.stringify(out, null, 4));
    }

    // A second view of the same file: writing through the first would load
    // the user's values back into the adapter.
    readonly property FileView writer: FileView {
        id: writerView
        path: layer.file.path
        preload: false
        printErrors: false
    }
}
