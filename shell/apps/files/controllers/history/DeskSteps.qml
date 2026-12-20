// The Desk's steps through history: back, forward and up one folder.
import QtQuick
import qs.apps.files
import "../../cloud/drive-paths.js" as DrivePaths

// `history` is the DeskHistory whose back and forward lists these move.
QtObject {
    id: root

    required property var history

    function goBack() {
        const h = history;
        if (h.back.length === 0)
            return;
        const path = h.back[h.back.length - 1];
        h.back = h.back.slice(0, -1);
        h.forward = h.forward.concat([h.folder.path]);
        h.leaving();
        h.enter(path);
    }

    function goForward() {
        const h = history;
        if (h.forward.length === 0)
            return;
        const path = h.forward[h.forward.length - 1];
        h.forward = h.forward.slice(0, -1);
        h.back = h.back.concat([h.folder.path]);
        h.leaving();
        h.enter(path);
    }

    function goUp() {
        const folder = history.folder;
        const path = folder.path;
        const up = folder.isDrive ? DrivePaths.parentOf(path) : (folder.isPacked ? Files.drive.packed.parentOf(path) : (path.startsWith("/") && path !== "/" ? Files.parentOf(path) : ""));
        if (up === "")
            return;
        history.pendingPaths = [path];
        history.navigate(up);
    }
}
