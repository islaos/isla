pragma Singleton

// The wallpaper Isla draws (modules.isla.wallpaper.enable): the folder's images and videos, each output's image or moving wallpaper with its poster, and picking, next, previous and random.
import QtQuick
import Quickshell
import qs.services.state

// On by default: the layer (wallpaper/WallpaperLayer) and every change
// here wait for ISLA_WALLPAPER=1, which the Home Manager option sets; off,
// the host draws its own. The choices are state.json keys (IslaSettings' wallpaper*). A
// change also becomes the palette's image (`paletteImage`), which matugen
// reads while the palette's source is the wallpaper.
Singleton {
    id: root

    readonly property bool enabled: Quickshell.env("ISLA_WALLPAPER") === "1" // i18n: not text
    readonly property var saved: IslaState.saved

    readonly property string home: Quickshell.env("HOME") // i18n: not text
    // Inside an isla-sandbox (which shares $HOME) the folder is always the
    // sandbox's own <sandbox>/wallpapers, so a test never lists or writes
    // the user's wallpapers.
    readonly property string sandbox: Quickshell.env("ISLA_SANDBOX_OWNED") || "" // i18n: not text
    readonly property string dir: sandbox !== "" ? sandbox + "/wallpapers" : saved.wallpaperDir || home + "/Pictures/wallpapers"
    // The folder as the page says it ("~/Pictures/wallpapers").
    readonly property string dirLabel: dir.startsWith(home + "/") ? "~" + dir.slice(home.length) : dir
    readonly property var images: folder.images
    readonly property var videos: folder.videos
    readonly property bool folderExists: folder.exists
    // The outputs' names, in Quickshell's order.
    readonly property var outputs: Quickshell.screens.map(s => s.name)
    // The moving wallpaper of each output ({kind, source, poster});
    // `moving` while any connected output has one.
    readonly property var motion: saved.wallpaperMotion ?? {}
    readonly property bool moving: enabled && outputs.some(o => !!motion[o])
    // The shaders' frame rate: 24, 30 or 60 fps, or "display" (every
    // refresh); anything else saved reads as 30.
    readonly property var rates: [24, 30, 60, "display"]
    readonly property var shaderRate: rates.includes(saved.wallpaperShaderRate) ? saved.wallpaperShaderRate : 30
    // How many times their own pace the shaders move: 1, 2, 4 or 8;
    // anything else saved reads as 1.
    readonly property var speeds: [1, 2, 4, 8]
    readonly property real shaderSpeed: speeds.includes(saved.wallpaperShaderSpeed) ? saved.wallpaperShaderSpeed : 1
    // The output whose poster becomes the palette's image once it is
    // written (the one a moving pick aimed at, or the first); not saved.
    property string paletteOutput: ""
    // Each output's wallpaper window, by output name (WallpaperLayer
    // registers itself), for the dev hooks' frame counts.
    property var layers: ({})
    // The source the Wallpaper page opens on next ("shaders", "videos"),
    // set by Features' rows and taken by the page as it opens; not saved.
    property string startKind: ""
    // The first output's image, the palette's image until a pick sets one.
    readonly property string first: enabled && IslaState.file.settled ? pathFor(outputs[0] ?? "") : ""

    onFirstChanged: {
        if (first !== "" && !saved.paletteImage)
            write({
                paletteImage: first
            });
    }

    // The image on `output`: its own, else another output's, else the
    // folder's first; "" with none.
    function pathFor(output) {
        const map = saved.wallpapers ?? {};
        if (map[output])
            return map[output];
        const any = Object.values(map).find(p => p);
        return any || (images.length > 0 ? images[0].path : "");
    }

    // The moving wallpaper on `output`, its own only; null for a still.
    function motionFor(output) {
        return enabled ? (motion[output] ?? null) : null;
    }

    // The outputs a pick for `output` changes: every connected one for "",
    // else that one; [] for one that is not connected.
    function targets(output) {
        return output ? (outputs.includes(output) ? [output] : []) : outputs;
    }

    // The shaders' frame rate, one of `rates`.
    function setShaderRate(rate) {
        if (rates.includes(rate))
            write({
                wallpaperShaderRate: rate
            });
    }

    // The shaders' speed, one of `speeds`.
    function setShaderSpeed(speed) {
        if (speeds.includes(speed))
            write({
                wallpaperShaderSpeed: speed
            });
    }

    // Pause behind windows (WallpaperActivity) on or off.
    function setPauseBehindWindows(on) {
        write({
            wallpaperPauseBehindWindows: on
        });
    }

    // Every change to the wallpaper's settings ({key: value}), written
    // together (SettingsFile.batch): key by key, a change landing while
    // the last write was under way was read back over (the still, the
    // palette image and the moving wallpaper, seen in the sandbox).
    function write(values) {
        IslaState.file.batch(() => {
            for (const key in values)
                IslaState.setIslandPref(key, values[key]);
        });
    }

    function register(output, layer) {
        layers = Object.assign({}, layers, {
            [output]: layer
        });
    }

    function unregister(output, layer) {
        if (layers[output] !== layer)
            return;
        const next = Object.assign({}, layers);
        delete next[output];
        layers = next;
    }

    readonly property var set: picks.set
    readonly property var setMotion: picks.setMotion
    readonly property var step: picks.step
    readonly property var next: picks.next
    readonly property var previous: picks.previous
    readonly property var random: picks.random
    readonly property var stepAmong: picks.stepAmong
    readonly property var posterReady: posters.ready
    readonly property var flushPosters: posters.flush

    function refresh() {
        folder.refresh();
    }

    WallpaperPick {
        id: picks

        wp: root
    }

    WallpaperPosters {
        id: posters

        wp: root
    }

    WallpaperFolder {
        id: folder

        dir: root.dir
    }
}
