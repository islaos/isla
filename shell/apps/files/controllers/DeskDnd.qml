// The Desk's drag and drop: what a drag carries, dropping it on a folder or a Drive place, shelf drags, and drags out of the island.
import QtQuick
import qs.apps.files
import "../cloud/drive-paths.js" as DrivePaths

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
    // The drag left the island and is a system drag now (SystemDrag):
    // other apps can take it. The focus grab stays up through it (letting
    // it go would end the drag), and the drop does not clear it.
    property bool outside: false
    // Shift held at the drop: copy instead of move.
    property bool copy: false

    // Drive entries do not drag (nothing takes them yet).
    function start(list, shelf) {
        if (picking || list.some(p => DrivePaths.isDrive(p)))
            return;
        paths = list;
        fromShelf = shelf;
        active = list.length > 0;
    }

    // The pointer left the island: the internal drag ends (its chip hides)
    // and the system drag takes over. Its drops, the Desk's own included,
    // only copy: an external drop never moves the sources.
    function leave() {
        if (!active || outside)
            return;
        copy = true;
        outside = true;
    }

    // The release: drops the internal drag. A system drag ends on its own
    // (ended), the pointer belongs to the compositor until then.
    function finish(asCopy) {
        if (outside)
            return;
        copy = asCopy;
        if (active)
            proxy.Drag.drop();
        reset();
    }

    function ended() {
        outside = false;
        reset();
    }

    function reset() {
        active = false;
        paths = [];
        fromShelf = false;
    }

    // A drop on `dir` (from the DropArea the proxy is released over);
    // files moved off the shelf leave it. On a Drive account or folder the
    // files are copied there once (driveCopy), Shift or not, and the
    // folder reloads if it is on screen.
    function dropOn(dir) {
        const list = paths;
        const shelf = fromShelf;
        if (DrivePaths.isDrive(dir)) {
            Files.drive.copy(list, dir, job => {
                if (job.state === "done" && root.ops.folder.path === dir)
                    root.ops.history.refresh();
            });
            return;
        }
        ops.transfer(list, dir, copy, job => {
            if (shelf && !root.copy && job.state === "done")
                Files.shelfRemove(list);
        });
    }
}
