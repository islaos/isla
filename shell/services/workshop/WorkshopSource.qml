pragma Singleton
pragma ComponentBehavior: Bound

// Wallpaper Engine's subscribed Workshop items from Steam's libraries, through isla-system: the ones that play, why the rest cannot, Wallpaper Engine's library when it is not mounted; watched by isla-system while shown, so Steam's downloads, updates and mounts appear by themselves.
import QtQuick
import Quickshell
import qs.services.core

// isla-system reads libraryfolders.vdf and every item's project.json
// (PROTOCOL.md, "Workshop"); nothing here parses either. Items come one
// per id, sorted (playable first, then by title), with their lower case
// `search` words, and a `stamp` that changes with any of them: an
// unchanged listing keeps `items` as it is (the grid's tiles stay). A
// playable item's `path` is `<content dir>/./<id>/<file>`: the native
// opener resolves what follows `/./` beneath the content dir through no
// symlink (docs/wallpaper/README.md, "Workshop"). Nothing runs until a
// view asks: while `pickerShown` or `pageShown`, isla-system watches the
// libraries (`workshopWatch`: inotify on the vdf and Wallpaper Engine's
// manifest, the content and item folders, or the nearest folder of a
// missing one; and the mount table, a mount counting only when it moves
// a Wallpaper Engine library's state) and its `workshopChanged` lists
// again.
Singleton {
    id: root

    // A listing came back (or failed) at least once.
    property bool loaded: false
    property bool listing: false
    // "helper" without isla-system, else its error code; "" when listed.
    property string error: ""
    // libraryfolders.vdf was found; some library holds Wallpaper Engine.
    property bool steam: false
    property bool installed: false
    // [{path, state ("ok", "unmounted", "unreadable"), we}]
    property var libraries: []
    // [{id, title, type, tags, search, library, file, size, path, playable, reason}]
    property var items: []
    property string stamp: ""
    property bool truncated: false
    // The views showing items set these (Binding), so watching stops
    // with them.
    property bool pickerShown: false
    property bool pageShown: false
    readonly property bool watching: pickerShown || pageShown
    readonly property var playable: items.filter(i => i.playable)
    // Wallpaper Engine's libraries that cannot be read now (removable
    // media not mounted).
    readonly property var unavailable: libraries.filter(l => l.we && l.state !== "ok").map(l => l.path)
    // id -> true, for the Workshop page's Subscribed mark.
    readonly property var ids: {
        const out = {};
        for (const item of items)
            out[item.id] = true;
        return out;
    }

    property int generation: 0
    property bool again: false

    // A Workshop video's path, by its mark.
    function owns(path) {
        return String(path ?? "").includes("/steamapps/workshop/content/431960/./");
    }

    function refresh() {
        if (listing) {
            again = true;
            return;
        }
        if (!IslaSystem.available && IslaSystem.failed) {
            loaded = true;
            error = "helper"; // i18n: not text
            return;
        }
        const gen = ++generation;
        listing = true;
        IslaSystem.request("workshopLibrary", {}, (ok, result) => {
            if (gen !== root.generation)
                return;
            root.listing = false;
            root.loaded = true;
            if (ok)
                root.listed(result);
            else
                root.error = String(result);
            if (root.again) {
                root.again = false;
                root.refresh();
            }
        });
    }

    function listed(result) {
        error = "";
        steam = result.steam === true;
        installed = result.installed === true;
        if (JSON.stringify(result.libraries) !== JSON.stringify(libraries))
            libraries = result.libraries ?? [];
        if (result.stamp !== stamp) {
            items = result.items ?? [];
            stamp = result.stamp ?? "";
        }
        truncated = result.truncated === true;
    }

    // The watch starts before the listing, so a change in between is seen.
    function watch() {
        IslaSystem.request("workshopWatch", {
            on: watching
        }, null);
        if (watching)
            refresh();
    }

    onWatchingChanged: watch()

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "workshopChanged" && root.watching)
                root.refresh();
        }

        // A restarted helper has no watch: it starts again.
        function onAvailableChanged() {
            if (IslaSystem.available && root.watching)
                root.watch();
        }
    }
}
