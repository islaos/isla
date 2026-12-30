// Shows files in the Desk: a `show` request, show in folder, and the selection a new listing applies.
import QtQuick
import qs.apps.files

// `history` is the DeskHistory it belongs to (pendingPaths, pendingRename,
// savedScroll, selection, rename, navigate, refresh).
QtObject {
    id: root

    required property var history

    // Applies a `show` request (Files.showing): "folders" opens the first
    // path; "items" opens the folder of the first with those in it
    // selected; "properties" adds its sheet.
    function show(request) {
        history.leaving();
        if (request.how === "folders") {
            history.navigate(request.paths[0]);
            return;
        }
        const dir = Files.parentOf(request.paths[0]);
        history.pendingPaths = request.paths.filter(p => Files.parentOf(p) === dir);
        history.navigate(dir);
        if (request.how === "properties")
            Files.request("stat", {
                "path": request.paths[0]
            }, (ok, result) => {
                if (ok)
                    root.history.propertiesWanted(result);
            });
    }

    function showInFolder(path) {
        history.pendingPaths = [path];
        history.navigate(Files.parentOf(path));
    }

    // Selects `paths` once a reload lists them (a job's results, a new
    // name), with a rename of the only one when `renaming`.
    function reloadSelecting(paths, renaming) {
        history.pendingPaths = paths;
        if (renaming)
            history.pendingRename = true;
        history.refresh();
    }

    // A listing arrived: keep (or apply pending) selection and scroll.
    function folderLoaded(reload) {
        const h = history;
        // A new folder with nothing to select needs no index of its paths.
        if (!reload && !h.pendingPaths.length)
            return;
        const index = {};
        const entries = h.folder.entries;
        for (let i = 0; i < entries.length; i++)
            index[entries[i].path] = i;
        // Pending paths not there yet (the watcher may beat the reply)
        // keep waiting for the next listing.
        if (h.pendingPaths.length && h.selection.selectListed(h.pendingPaths, index)) {
            if (h.pendingRename && h.pendingPaths.length === 1)
                h.rename.path = h.pendingPaths[0];
            h.pendingPaths = [];
            h.pendingRename = false;
            return;
        }
        if (!reload)
            return;
        h.selection.keepListed(index);
        const target = h.savedScroll;
        Qt.callLater(() => {
            const v = root.history.scroller;
            if (v)
                v.contentY = v.originY + Math.min(target, Math.max(0, v.contentHeight - v.height));
        });
    }
}
