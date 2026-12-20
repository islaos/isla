pragma ComponentBehavior: Bound

// Picking the wallpaper: a still or a moving one on one output or all, and stepping through the folder's images or a list of sources (next, previous, random).
import QtQuick

QtObject {
    id: root

    // The Wallpaper singleton, whose settings a pick writes.
    required property var wp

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
        if (!wp.enabled || !path || wp.targets(output).length === 0)
            return false;
        const next = Object.assign({}, wp.saved.wallpapers ?? {});
        for (const name of wp.outputs)
            next[name] = output && name !== output ? wp.pathFor(name) : path;
        const moving = Object.assign({}, wp.motion);
        for (const name of wp.targets(output))
            delete moving[name];
        wp.write({
            wallpapers: next,
            paletteImage: path,
            wallpaperMotion: moving
        });
        // This pick has the palette now, not a shader's poster still on
        // its way.
        wp.paletteOutput = "";
        return true;
    }

    // A moving wallpaper (`source` "shader:<name>" or a video's absolute
    // path) on `output` ("" for every one). The still under it stays until
    // the layer writes the poster (posterReady), which then takes its
    // place. Picking a video again tries it again if it failed before.
    function setMotion(source, output) {
        const names = wp.targets(output);
        const kind = Shaders.nameOf(source) !== "" ? "shader" : Videos.isVideo(source) ? "video" : "";
        if (!wp.enabled || kind === "" || names.length === 0)
            return false;
        Videos.forget(source);
        const next = Object.assign({}, wp.motion);
        for (const name of names) {
            const was = wp.motion[name];
            next[name] = {
                kind: kind,
                source: source,
                poster: was && was.source === source ? was.poster : ""
            };
        }
        wp.write({
            wallpaperMotion: next
        });
        wp.paletteOutput = names[0];
        return true;
    }

    // The image `by` places from the one on `output` (or the first
    // output's), in name order, wrapping.
    function step(output, by) {
        if (wp.images.length === 0)
            return;
        const at = wp.images.findIndex(i => i.path === wp.pathFor(output || wp.outputs[0]));
        set(wp.images[((at < 0 ? 0 : at + by) % wp.images.length + wp.images.length) % wp.images.length].path, output);
    }

    function next(output) {
        step(output, 1);
    }

    function previous(output) {
        step(output, -1);
    }

    // Another image than the one on `output`, at random.
    function random(output) {
        if (wp.images.length === 0)
            return;
        const now = wp.pathFor(output || wp.outputs[0]);
        const others = wp.images.filter(i => i.path !== now);
        const pool = others.length > 0 ? others : wp.images;
        set(pool[Math.floor(Math.random() * pool.length)].path, output);
    }

    // The source `by` places from the one on `output` (or the first
    // output's) among `sources`, wrapping; with `by` 0, another at random.
    // From a still or another kind it starts at the first.
    function stepAmong(sources, output, by) {
        if (sources.length === 0)
            return;
        const now = sources.indexOf(wp.motionFor(output || wp.outputs[0])?.source ?? "");
        let at = now < 0 ? 0 : ((now + by) % sources.length + sources.length) % sources.length;
        if (by === 0 && sources.length > 1)
            at = (Math.max(now, 0) + 1 + Math.floor(Math.random() * (sources.length - 1))) % sources.length;
        setMotion(sources[at], output);
    }
}
