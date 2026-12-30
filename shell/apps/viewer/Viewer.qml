pragma Singleton

// Isla Viewer's state: the monitor it is open on, the file shown among its folder's pictures and videos, paging, and its actions (Copy, Edit in Annotate, Show in Isla Files, Move to Trash with Undo) with their toast.
import QtQuick
import qs.apps.viewer.core
import qs.apps.viewer.native
import qs.services.annotate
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
ViewerActions {
    id: root

    // `file` absolute (a file:// URI is decoded); "missing" without one,
    // "unsupported" for a type the viewer does not open (by its name; the
    // player checks the bytes), "unavailable" when Isla.Viewer did not
    // load or its player cannot run (not installed, no bubblewrap),
    // "locked" while the session is. `fromFiles` (Files passes true) makes
    // back() reopen Files on the folder.
    function open(file, where, fromFiles) {
        let p = String(file ?? "").trim();
        if (p.startsWith("file://"))
            p = decodeURIComponent(p.slice(7));
        if (!p.startsWith("/"))
            return "missing"; // i18n: not text
        if (Media.mimeOfPath(p) === "")
            return "unsupported"; // i18n: not text
        if (!ViewerKit.ok || !ViewerKit.available)
            return "unavailable"; // i18n: not text
        if (IslaSystem.locked)
            return "locked"; // i18n: not text
        const target = IslaState.targetScreen(where);
        if (Annotate.active && Annotate.screen === target) {
            waiting = {
                "path": p,
                "screen": target,
                "files": fromFiles === true
            };
            return "opened"; // i18n: not text
        }
        show(p, target, fromFiles);
        return "opened"; // i18n: not text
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
                Qt.callLater(() => root.show(w.path, w.screen, w.files));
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
