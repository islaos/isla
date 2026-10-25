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
    // The output whose poster becomes the palette's image once it is
    // written (the one a moving pick aimed at, or the first); not saved.
    property string paletteOutput: ""
    // Each output's wallpaper window, by output name (WallpaperLayer
    // registers itself), for the dev hooks' frame counts.
    property var layers: ({})
    // Posters written this turn, by output ({source, path}), for flushPosters.
    property var pendingPosters: ({})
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

    // `output` "" is every connected output; one that is not connected
    // changes nothing (false). The saved map is the start, so an unplugged
    // monitor keeps its image; each connected one keeps what it shows now
    // (an output with no image of its own shows another's), so setting one
    // never moves the rest. A still replaces the moving wallpaper there. A
    // video is never a still (the lock screen and matugen read stills): it
    // goes to setMotion.
    function set(path, output) {
        if (Videos.isVideo(path))
            return setMotion(path, output);
        if (!enabled || !path || targets(output).length === 0)
            return false;
        const next = Object.assign({}, saved.wallpapers ?? {});
        for (const name of outputs)
            next[name] = output && name !== output ? pathFor(name) : path;
        const moving = Object.assign({}, motion);
        for (const name of targets(output))
            delete moving[name];
        root.write({
            wallpapers: next,
            paletteImage: path,
            wallpaperMotion: moving
        });
        // This pick has the palette now, not a shader's poster still on
        // its way.
        paletteOutput = "";
        return true;
    }

    // A moving wallpaper (`source` "shader:<name>" or a video's absolute
    // path) on `output` ("" for every one). The still under it stays until
    // the layer writes the poster (posterReady), which then takes its
    // place. Picking a video again tries it again if it failed before.
    function setMotion(source, output) {
        const names = targets(output);
        const kind = Shaders.nameOf(source) !== "" ? "shader" : Videos.isVideo(source) ? "video" : "";
        if (!enabled || kind === "" || names.length === 0)
            return false;
        Videos.forget(source);
        const next = Object.assign({}, motion);
        for (const name of names) {
            const was = motion[name];
            next[name] = {
                kind: kind,
                source: source,
                poster: was && was.source === source ? was.poster : ""
            };
        }
        write({
            wallpaperMotion: next
        });
        paletteOutput = names[0];
        return true;
    }

    // The shaders' frame rate, one of `rates`.
    function setShaderRate(rate) {
        if (rates.includes(rate))
            write({
                wallpaperShaderRate: rate
            });
    }

    // Pause behind windows (WallpaperActivity) on or off.
    function setPauseBehindWindows(on) {
        write({
            wallpaperPauseBehindWindows: on
        });
    }

    // The layer wrote `path`, the poster of `source` on `output`: it
    // becomes that output's still, and the palette's image when the pick
    // aimed there or the palette read the poster it replaces (a light and
    // dark switch draws a new one). Posters arriving in one turn (both
    // outputs of one size share one) are written together, in one write
    // of the file (write()).
    function posterReady(output, source, path) {
        if (!enabled || !path)
            return;
        pendingPosters = Object.assign({}, pendingPosters, {
            [output]: {
                source: source,
                path: path
            }
        });
        Qt.callLater(flushPosters);
    }

    function flushPosters() {
        const ready = Object.entries(pendingPosters).filter(([o, p]) => motion[o]?.source === p.source);
        pendingPosters = {};
        if (ready.length === 0)
            return;
        const stills = Object.assign({}, saved.wallpapers ?? {});
        const moving = Object.assign({}, motion);
        let palette = saved.paletteImage;
        for (const [output, p] of ready) {
            const before = stills[output] ?? "";
            if (paletteOutput === output || (before !== "" && palette === before))
                palette = p.path;
            if (paletteOutput === output)
                paletteOutput = "";
            stills[output] = p.path;
            moving[output] = Object.assign({}, moving[output], {
                poster: p.path
            });
        }
        root.write({
            wallpapers: stills,
            paletteImage: palette,
            wallpaperMotion: moving
        });
    }

    // Every change to the wallpaper's settings ({key: value}): the keys
    // change together (`batching` holds the per-key write), then one
    // synchronous write of state.json (`blockWrites`). Changed key by key,
    // each change started an asynchronous write, and a change landing while
    // one was under way was read back over (the still, the palette image
    // and the moving wallpaper, seen in the sandbox).
    function write(values) {
        const file = IslaState.file;
        // A write nested in another (a key's change running a handler that
        // writes, as onFirstChanged does) changes its keys inside the outer
        // batch; only the outermost writes the file.
        const outer = file.batching;
        file.batching = true;
        for (const key in values)
            IslaState.setIslandPref(key, values[key]);
        file.batching = outer;
        if (outer)
            return;
        file.blockWrites = true;
        file.writeAdapter();
        file.blockWrites = false;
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

    // The source `by` places from the one on `output` (or the first
    // output's) among `sources`, wrapping; with `by` 0, another at random.
    // From a still or another kind it starts at the first.
    function stepAmong(sources, output, by) {
        if (sources.length === 0)
            return;
        const now = sources.indexOf(motionFor(output || outputs[0])?.source ?? "");
        let at = now < 0 ? 0 : ((now + by) % sources.length + sources.length) % sources.length;
        if (by === 0 && sources.length > 1)
            at = (Math.max(now, 0) + 1 + Math.floor(Math.random() * (sources.length - 1))) % sources.length;
        setMotion(sources[at], output);
    }

    function stepShader(output, by) {
        stepAmong(Shaders.list.map(s => "shader:" + s.name), output, by);
    }

    function stepVideo(output, by) {
        stepAmong(videos.map(v => v.path), output, by);
    }

    function refresh() {
        folder.refresh();
    }

    WallpaperFolder {
        id: folder

        dir: root.dir
    }
}

