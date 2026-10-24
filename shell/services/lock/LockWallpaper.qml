pragma Singleton

// The picture behind the lock screen: each monitor's wallpaper, from Isla's own state when Isla draws the wallpaper (ISLA_WALLPAPER=1, with its folder's first image when nothing is picked yet), else from Noctalia's settings, followed as it changes.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.wallpaper
import "wallpaper.js" as Noctalia

// Isla's wallpaper (modules.isla.wallpaper) keeps each output's image in
// $XDG_STATE_HOME/isla/state.json (`wallpapers`: {output: path}); an
// output without one shows another's, and with no pick at all the
// folder's first image (`wallpaperDir`, else ~/Pictures/wallpapers; in a
// sandbox always its own `wallpapers`), as services/wallpaper's pathFor
// does. Noctalia keeps it in
// $XDG_STATE_HOME/noctalia/settings.toml (`[wallpaper.monitors.DP-2]
// path`, `[wallpaper.default] path`). Either file is followed through
// inotify: the island bakes the lock's backdrops as it changes
// (LockBakes), and the lock picks a change up too. Only a change whose
// paths differ is passed on. No file, or no path for a monitor: the
// lock's backdrop is the plain dark ground. The lock process gets
// ISLA_WALLPAPER from its wrapper as the island does.
Singleton {
    id: root

    readonly property bool isla: Quickshell.env("ISLA_WALLPAPER") === "1"
    readonly property string home: Quickshell.env("HOME")
    readonly property string stateDir: Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")
    // Inside an isla-sandbox (which shares $HOME) the folder is the
    // sandbox's own, as services/wallpaper's: never the user's.
    readonly property string sandbox: Quickshell.env("ISLA_SANDBOX_OWNED") || ""
    readonly property string defaultDir: sandbox !== "" ? sandbox + "/wallpapers" : home + "/Pictures/wallpapers"
    property var paths: ({
            monitors: {},
            fallback: ""
        })
    // Isla's folder, read from state.json; "" until known.
    property string dir: ""

    function pathFor(screenName) {
        const own = paths.monitors[screenName] ?? paths.fallback;
        if (own !== "" || !isla)
            return own;
        return folder.images.length > 0 ? folder.images[0].path : "";
    }

    function take(next) {
        if (JSON.stringify(next) !== JSON.stringify(paths))
            paths = next;
    }

    // Isla's map: the first output's image stands in for the others.
    function fromState(text) {
        let state = {};
        try {
            state = JSON.parse(text) ?? {};
        } catch (e) {
            state = {};
        }
        dir = sandbox !== "" ? defaultDir : state.wallpaperDir || defaultDir;
        const map = state.wallpapers ?? {};
        const monitors = {};
        for (const name of Object.keys(map))
            if (typeof map[name] === "string" && map[name] !== "")
                monitors[name] = map[name];
        return {
            monitors: monitors,
            fallback: Object.values(monitors)[0] ?? ""
        };
    }

    FileView {
        path: root.isla ? root.stateDir + "/isla/state.json" : root.stateDir + "/noctalia/settings.toml"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.take(root.isla ? root.fromState(text()) : Noctalia.parse(text()))
        onLoadFailed: if (root.isla)
            root.dir = root.defaultDir
    }

    // Only with Isla's wallpaper: the images for no pick at all.
    WallpaperFolder {
        id: folder

        dir: root.isla && root.dir !== "" ? root.dir : ""
    }
}
