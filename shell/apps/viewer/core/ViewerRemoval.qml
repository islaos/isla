// What the viewer does as ViewerTrash's jobs end: the file leaves the folder, an error is said, or Undo brings it back.
import QtQuick
import qs.apps.files

ViewerTrash {
    id: removal

    // ViewerActions.
    required property var viewer

    // Takes the trashed file out; the one on screen stays unless it was that.
    function drop(gone) {
        const at = viewer.entries.findIndex(e => e.path === gone);
        if (viewer.screen === "" || at < 0)
            return;
        const rest = viewer.entries.slice(0, at).concat(viewer.entries.slice(at + 1));
        if (rest.length === 0) {
            viewer.close();
        } else {
            const kept = rest.findIndex(e => e.path === viewer.path);
            viewer.publish(rest, kept >= 0 ? kept : Math.min(at, rest.length - 1));
            viewer.path = rest[viewer.index].path;
        }
        viewer.toast(qsTrId("viewer.viewerRemoval.movedToTrash"), true);
    }

    function inFolder(item) {
        return viewer.screen !== "" && Files.parentOf(item.path) === viewer.folder;
    }

    onMoved: item => drop(item.path)
    onFailed: (item, error) => {
        if (inFolder(item))
            viewer.toast(error, false);
    }
    onRestored: (item, at) => {
        if (!inFolder(item))
            return;
        const i = Math.min(at, viewer.entries.length);
        viewer.publish(viewer.entries.slice(0, i).concat([item], viewer.entries.slice(i)), i);
        viewer.path = item.path;
    }
}
