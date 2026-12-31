// Isla Viewer's state layer: the monitor, the file shown among its folder's pictures and videos, paging, the toast and the resume memory.
import QtQuick
import Quickshell
import qs.apps.files
import "../media.js" as Media
import "../../../services/i18n/fill.js" as Fill

// The base of the Viewer singleton (ViewerActions adds the actions on it,
// Viewer.qml the opening). Only state and what moves it lives here.
Singleton {
    id: root

    // Output the viewer is open on; empty when closed.
    property string screen: ""
    // The output it just left, while that island's pill shrinks back.
    property string leaving: ""
    property string path: ""
    // Opened from a Files window: closing it by hand (Esc, the close
    // button) reopens Files on the folder, so Esc undoes one layer.
    property bool fromFiles: false
    property var entries: []
    property int index: -1
    // The list and the index together, written as one by publish(): what
    // the shown file is read from, so no binding sees a new list with the
    // old index (that would hand the opened file's slot another source).
    property var listing: ({
            "entries": [],
            "index": -1
        })
    property var frame: null
    // The zoom hint showed this session (it shows once).
    property bool hinted: false
    // An open waiting for Annotate to leave its monitor: {path, screen}.
    property var waiting: null
    // The toast: its words, whether it offers Undo, and a serial a new
    // toast bumps (the view restarts its timer on it).
    property string toastText: ""
    property bool toastUndo: false
    property int toastSerial: 0

    // Where each video was left this session: {path: {ms, at}}.
    property var resumes: ({})

    readonly property var entry: listing.index >= 0 && listing.index < listing.entries.length ? listing.entries[listing.index] : null
    readonly property bool video: entry !== null && Media.isVideo(entry)
    readonly property string folder: Files.parentOf(path)
    // "Pictures/Screenshots" under the home, else the folder's path.
    readonly property string folderLabel: folder === Files.home ? qsTrId("viewer.viewerState.home") : folder.startsWith(Files.home + "/") ? folder.slice(Files.home.length + 1) : folder
    readonly property string position: entries.length > 0 ? Fill.fill(qsTrId("viewer.viewerState.ofIn"), [index + 1, entries.length, folderLabel]) : folderLabel

    // The monitor the viewer leaves keeps its island's canvas whole until
    // the pill has shrunk back (IslaWindow's size reads holds()).
    function leave(next) {
        if (screen === "" || screen === next)
            return;
        leaving = screen;
        leavingTimer.restart();
    }

    function holds(output) {
        return output !== "" && (screen === output || leaving === output);
    }

    function go(i) {
        if (i < 0 || i >= entries.length || i === index)
            return;
        publish(entries, i);
        path = entries[i].path;
    }

    function publish(list, at) {
        listing = {
            "entries": list,
            "index": at
        };
        if (entries !== list)
            entries = list;
        index = at;
    }

    function next() {
        go(index + 1);
    }

    function prev() {
        go(index - 1);
    }

    function first() {
        go(0);
    }

    function last() {
        go(entries.length - 1);
    }

    function toast(text, undo) {
        toastText = text;
        toastUndo = !!undo;
        toastSerial++;
    }

    // A video opened again within the hour starts where it was left,
    // unless that was its last 2 s.
    function remember(file, ms) {
        resumes[file] = {
            "ms": ms,
            "at": Date.now()
        };
    }

    function resumeAt(file, durationMs) {
        const r = resumes[file];
        if (!r || Date.now() - r.at > 3600000 || (durationMs > 0 && r.ms > durationMs - 2000))
            return 0;
        return r.ms;
    }

    // Longer than the pill's spring back from the viewer's size.
    Timer {
        id: leavingTimer

        interval: 900
        onTriggered: root.leaving = ""
    }
}
