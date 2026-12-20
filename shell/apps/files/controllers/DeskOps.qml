// The Desk's file operations through the core: copy, move, trash, delete, paste, new, archives, shelf, eject.
import QtQuick
import qs.apps.files
import qs.apps.files.controllers.ops

// The last layer of DeskOps (the others are in ops/): the shelf and the
// sidebar's places, on top of everything the layers below do.
DeskOpsMake {
    id: root

    function addToShelf(given) {
        const paths = local(given);
        if (paths.length === 0)
            return;
        Files.shelfAdd(paths);
        toast("Added " + paths.length + (paths.length === 1 ? " item" : " items") + " to the shelf");
    }

    // Adds the folder at `path` to the sidebar (the GTK bookmarks), or
    // takes it off; the sidebar follows through `placesChanged`.
    function setBookmark(path, add) {
        Files.request(add ? "addBookmark" : "removeBookmark", {
            "path": path
        }, (ok, result) => {
            if (!ok)
                root.toast((add ? "Could not add to the sidebar: " : "Could not remove from the sidebar: ") + result);
        });
    }

    // Moves (or copies) everything on the shelf here; moved files leave
    // the shelf once the job is done.
    function dropShelf(copy) {
        const paths = Files.shelf.map(item => item.path);
        if (paths.length === 0 || !canWrite())
            return;
        transfer(paths, folder.path, copy, job => {
            if (!copy && job.state === "done")
                Files.shelfRemove(paths);
        });
    }

    function eject(place) {
        if (folder.path === place.path || folder.path.startsWith(place.path + "/"))
            history.navigate(Files.home);
        Files.request("unmount", {
            "device": place.device,
            "eject": true
        }, (ok, result) => {
            root.toast(ok ? place.name + " can be removed" : "Could not eject " + place.name + ": " + result);
        });
    }
}
