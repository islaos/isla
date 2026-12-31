// A JSON file in Isla's state folder: read as the shell starts, written whole on each change.
import QtQuick
import Quickshell
import Quickshell.Io

FileView {
    id: file

    required property string name
    property var empty: ({})
    property var data: empty
    // The file was read, or found missing.
    property bool settled: false
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/isla" // i18n: not text

    function read() {
        try {
            data = Object.assign({}, empty, JSON.parse(text()));
        } catch (e) {
            console.warn("isla: " + name + " does not parse, using the defaults"); // i18n: not text
        }
        settled = true;
    }

    // Merges `changes` in and writes.
    function save(changes) {
        data = Object.assign({}, data, changes);
        setText(JSON.stringify(data, null, 2) + "\n");
    }

    path: dir + "/" + name
    printErrors: false
    atomicWrites: true
    onLoaded: read()
    onLoadFailed: settled = true

    readonly property Process mkdir: Process {
        running: true
        command: ["mkdir", "-p", file.dir]
    }
}
