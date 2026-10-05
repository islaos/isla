// The Desk's drag and drop: what a drag carries, dropping it on a folder, and shelf drags.
import QtQuick
import qs.apps.files

QtObject {
    id: root

    required property DeskOps ops
    // The item the drag moves (the Desk's drag proxy).
    required property Item proxy
    // Picks drag nothing.
    property bool picking: false

    property var paths: []
    property bool active: false
    property bool fromShelf: false
    // Shift held at the drop: copy instead of move.
    property bool copy: false

    function start(list, shelf) {
        if (picking)
            return;
        paths = list;
        fromShelf = shelf;
        active = list.length > 0;
    }

    function finish(asCopy) {
        copy = asCopy;
        if (active)
            proxy.Drag.drop();
        active = false;
        paths = [];
        fromShelf = false;
    }

    // A drop on `dir` (from the DropArea the proxy is released over);
    // files moved off the shelf leave it.
    function dropOn(dir) {
        const list = paths;
        const shelf = fromShelf;
        ops.transfer(list, dir, copy, job => {
            if (shelf && !root.copy && job.state === "done")
                Files.shelfRemove(list);
        });
    }
}
