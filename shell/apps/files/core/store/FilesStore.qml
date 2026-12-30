// The state and small helpers Files shares: home, places, shelf, the in-island clipboard, and the formatting wrappers.
import QtQuick
import Quickshell
import "../format.js" as Format

// The base of the `Files` singleton. Its owner sets `core` to the core
// process, which the shelf, places and clipboard calls go through.
Singleton {
    id: store

    // The core process (CoreProcess): `request(cmd, args, callback)`.
    property var core: null
    property string home: Quickshell.env("HOME") // i18n: not text

    property var places: []
    property int trashCount: 0
    property var shelf: []
    // Copy/Cut inside Files: paths and whether a paste moves them.
    property var clip: ({
            "paths": [],
            "cut": false
        })

    function fileUrl(path) {
        return Format.fileUrl(path);
    }

    // Home shortened to "~".
    function tilde(path) {
        return Format.tilde(path, home);
    }

    function baseName(path) {
        return Format.baseName(path);
    }

    function parentOf(path) {
        return Format.parentOf(path);
    }

    function formatSize(bytes) {
        return Format.formatSize(bytes);
    }

    // "09:14" today, "Yesterday", the weekday this week, "Sep 30" this
    // year, "Sep 30 2024" before.
    function formatDate(seconds) {
        return Format.formatDate(seconds);
    }

    function setClip(paths, cut) {
        clip = {
            "paths": paths.slice(),
            "cut": cut
        };
        core.request("clipboard", {
            "paths": paths,
            "cut": cut
        });
    }

    function refreshPlaces() {
        core.request("places", {}, (ok, result) => {
            if (ok) {
                store.places = result.places;
                store.trashCount = result.trashCount;
            }
        });
    }

    function refreshShelf() {
        core.request("shelf", {}, (ok, result) => {
            if (ok)
                store.shelf = result.items;
        });
    }

    function shelfAdd(paths) {
        core.request("shelfAdd", {
            "paths": paths
        });
    }

    function shelfRemove(paths) {
        core.request("shelfRemove", {
            "paths": paths
        });
    }

    function shelfClear() {
        core.request("shelfClear", {});
    }

    function onShelf(path) {
        return shelf.some(item => item.path === path);
    }
}
