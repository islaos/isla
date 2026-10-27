pragma Singleton

// Isla Viewer's state: the monitor it is open on, the file shown among its folder's pictures and videos, paging, and its actions (Copy, Edit in Annotate, Show in Isla Files, Move to Trash with Undo) with their toast.
import QtQuick
import Quickshell
import qs.apps.files
import qs.apps.viewer.core
import qs.apps.viewer.native
import qs.services.annotate
import qs.services.clipboard
import qs.services.core
import qs.services.state
import "media.js" as Media

// One app view at a time, like Settings: opening closes the launcher and
// every other app (IslaState.closeApps), and any of those opening closes
// this one (appsClosing). The file shows at once; its folder (ViewerFolder)
// fills `entries` a moment later. While Annotate runs on the monitor the
// viewer would open on, the open waits for it to end. Nothing is decoded
// here: the view's native items (native/, Isla.Viewer) run the sandboxed
// player. `frame` is the open view's frame (its port, picture and video),
// for Copy's and Edit's exports and the dev hook.
Singleton {
    id: root

    // Output the viewer is open on; empty when closed.
    property string screen: ""
    // The output it just left, while that island's pill shrinks back.
    property string leaving: ""
    property string path: ""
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
    readonly property string folderLabel: folder === Files.home ? "Home" : folder.startsWith(Files.home + "/") ? folder.slice(Files.home.length + 1) : folder
    readonly property string position: entries.length > 0 ? (index + 1) + " of " + entries.length + " in " + folderLabel : folderLabel

    // An Edit or Copy export on its way belongs to the file it was asked
    // for.
    onPathChanged: {
        editor.cancel();
        copier.cancel();
    }

    // `file` absolute (a file:// URI is decoded); "missing" without one,
    // "unsupported" for a type the viewer does not open (by its name; the
    // player checks the bytes), "unavailable" when Isla.Viewer did not
    // load or its player cannot run (not installed, no bubblewrap),
    // "locked" while the session is.
    function open(file, where) {
        let p = String(file ?? "").trim();
        if (p.startsWith("file://"))
            p = decodeURIComponent(p.slice(7));
        if (!p.startsWith("/"))
            return "missing";
        if (Media.mimeOfPath(p) === "")
            return "unsupported";
        if (!ViewerKit.ok || !ViewerKit.available)
            return "unavailable";
        if (IslaSystem.locked)
            return "locked";
        const target = IslaState.targetScreen(where);
        if (Annotate.active && Annotate.screen === target) {
            waiting = {
                "path": p,
                "screen": target
            };
            return "opened";
        }
        show(p, target);
        return "opened";
    }

    function show(p, target) {
        IslaState.closeApps("viewer");
        waiting = null;
        trash.forget();
        toastText = "";
        path = p;
        publish([Media.stub(p)], 0);
        leave(target);
        screen = target;
        folderList.load(p);
    }

    function close() {
        folderList.cancel();
        editor.cancel();
        copier.cancel();
        waiting = null;
        leave("");
        screen = "";
    }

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

    // A picture as the player's PNG of it, a video as the file
    // (ViewerCopy); a toast says Copied, or why nothing was.
    function copy() {
        if (entry !== null)
            copier.copy(frame !== null ? frame.picture : null, path, video);
    }

    function copyPath() {
        Clipboard.copyText(Files.tilde(path), () => root.toast("Copied", false));
    }

    // A picture shown or refused (the button's and E's gate): a refused
    // one answers with the well's reason.
    function edit() {
        if (frame !== null && frame.canEdit)
            editor.start(frame.picture, path, screen);
    }

    // Files on the folder with the file selected; opening it closes this.
    function showInFiles() {
        if (entry !== null)
            Files.show("items", [path]);
    }

    function moveToTrash() {
        if (entry !== null)
            trash.trash(entry, index);
    }

    function undo() {
        if (toastUndo && toastText !== "") {
            toastText = "";
            trash.undo();
        }
    }

    function drop(at) {
        const rest = entries.slice(0, at).concat(entries.slice(at + 1));
        if (rest.length === 0) {
            close();
            return;
        }
        publish(rest, Math.min(at, rest.length - 1));
        path = rest[index].path;
    }

    function putBack(item, at) {
        const i = Math.min(at, entries.length);
        publish(entries.slice(0, i).concat([item], entries.slice(i)), i);
        path = item.path;
    }

    ViewerFolder {
        id: folderList

        onLoaded: (list, at) => root.publish(list, at)
    }

    ViewerTrash {
        id: trash

        onMoved: (item, at) => {
            root.drop(at);
            root.toast("Moved to Trash", true);
        }
        onFailed: (item, at, error) => {
            if (root.screen === "" || Files.parentOf(item.path) !== root.folder)
                return;
            root.putBack(item, at);
            root.toast(error, false);
        }
        onRestored: (item, at) => {
            if (root.screen !== "" && Files.parentOf(item.path) === root.folder)
                root.putBack(item, at);
        }
    }

    ViewerEdit {
        id: editor

        onLeave: root.close()
        onRefused: words => root.toast(words, false)
    }

    ViewerCopy {
        id: copier

        onDone: words => root.toast(words, false)
    }

    // Longer than the pill's spring back from the viewer's size.
    Timer {
        id: leavingTimer

        interval: 900
        onTriggered: root.leaving = ""
    }

    Connections {
        target: IslaState

        function onAppsClosing(keep) {
            if (keep !== "viewer")
                root.close();
        }
    }

    // An open waiting for Annotate is dropped if the session locks (the
    // lock cancels Annotate, which would replay it under the lock).
    Connections {
        target: Annotate

        function onActiveChanged() {
            const w = root.waiting;
            if (Annotate.active || w === null)
                return;
            root.waiting = null;
            if (!IslaSystem.locked)
                Qt.callLater(() => root.show(w.path, w.screen));
        }
    }

    Connections {
        target: IslaSystem

        function onLockedChanged() {
            if (IslaSystem.locked)
                root.waiting = null;
        }
    }
}
