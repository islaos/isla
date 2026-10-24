pragma Singleton

// The wallpaper Isla draws (modules.isla.wallpaper.enable): the folder's images, each output's image, and picking, next, previous and random.
import QtQuick
import Quickshell
import qs.services.state

// Off by default: Noctalia draws the wallpaper today, and two background
// layers must never run at once, so the layer (wallpaper/WallpaperLayer)
// and every change here wait for ISLA_WALLPAPER=1 (the Home Manager option
// sets it). The choices are state.json keys (IslaSettings' wallpaper*). A
// change also becomes the palette's image (`paletteImage`), which matugen
// reads while the palette's source is the wallpaper.
Singleton {
    id: root

    readonly property bool enabled: Quickshell.env("ISLA_WALLPAPER") === "1"
    readonly property var saved: IslaState.saved

    readonly property string home: Quickshell.env("HOME")
    // Inside an isla-sandbox (which shares $HOME) the folder is always the
    // sandbox's own <sandbox>/wallpapers, so a test never lists or writes
    // the user's wallpapers.
    readonly property string sandbox: Quickshell.env("ISLA_SANDBOX_OWNED") || ""
    readonly property string dir: sandbox !== "" ? sandbox + "/wallpapers" : saved.wallpaperDir || home + "/Pictures/wallpapers"
    // The folder as the page says it ("~/Pictures/wallpapers").
    readonly property string dirLabel: dir.startsWith(home + "/") ? "~" + dir.slice(home.length) : dir
    readonly property var images: folder.images
    readonly property bool folderExists: folder.exists
    // The outputs' names, in Quickshell's order.
    readonly property var outputs: Quickshell.screens.map(s => s.name)
    // The first output's image, the palette's image until a pick sets one.
    readonly property string first: enabled && IslaState.file.settled ? pathFor(outputs[0] ?? "") : ""

    onFirstChanged: {
        if (first !== "" && !saved.paletteImage)
            IslaState.setIslandPref("paletteImage", first);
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

    // `output` "" is every output.
    // `output` "" is every connected output; one that is not connected
    // changes nothing (false). The saved map is the start, so an unplugged
    // monitor keeps its image; each connected one keeps what it shows now
    // (an output with no image of its own shows another's), so setting one
    // never moves the rest.
    function set(path, output) {
        if (!enabled || !path || (output && !outputs.includes(output)))
            return false;
        const next = Object.assign({}, saved.wallpapers ?? {});
        for (const name of outputs)
            next[name] = output && name !== output ? pathFor(name) : path;
        IslaState.setIslandPref("wallpapers", next);
        IslaState.setIslandPref("paletteImage", path);
        return true;
    }

    // The image `by` places from the one on `output` (or the first
    // output's), in name order, wrapping.
    function step(output, by) {
        if (images.length === 0)
            return;
        const at = images.findIndex(i => i.path === pathFor(output || outputs[0]));
        set(images[((at < 0 ? 0 : at + by) % images.length + images.length) % images.length].path, output);
    }

    function next(output) {
        step(output, 1);
    }

    function previous(output) {
        step(output, -1);
    }

    // Another image than the one on `output`, at random.
    function random(output) {
        if (images.length === 0)
            return;
        const now = pathFor(output || outputs[0]);
        const others = images.filter(i => i.path !== now);
        const pool = others.length > 0 ? others : images;
        set(pool[Math.floor(Math.random() * pool.length)].path, output);
    }

    function refresh() {
        folder.refresh();
    }

    WallpaperFolder {
        id: folder

        dir: root.dir
    }
}
