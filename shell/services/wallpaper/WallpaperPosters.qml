pragma ComponentBehavior: Bound

// The still behind a moving wallpaper: the posters the layers write become each output's image, and the palette's image when the pick aimed there.
import QtQuick

QtObject {
    id: root

    // The Wallpaper singleton, whose settings a poster writes.
    required property var wp
    // Posters written this turn, by output ({source, path}), for flush.
    property var pending: ({})

    // The layer wrote `path`, the poster of `source` on `output`: it
    // becomes that output's still, and the palette's image when the pick
    // aimed there or the palette read the poster it replaces (a light and
    // dark switch draws a new one). Posters arriving in one turn (both
    // wp.outputs of one size share one) are written together, in one wp.write
    // of the file (wp.write()).
    function ready(output, source, path) {
        if (!wp.enabled || !path)
            return;
        pending = Object.assign({}, pending, {
            [output]: {
                source: source,
                path: path
            }
        });
        Qt.callLater(flush);
    }

    function flush() {
        const ready = Object.entries(pending).filter(([o, p]) => wp.motion[o]?.source === p.source);
        pending = {};
        if (ready.length === 0)
            return;
        const stills = Object.assign({}, wp.saved.wallpapers ?? {});
        const moving = Object.assign({}, wp.motion);
        let palette = wp.saved.paletteImage;
        for (const [output, p] of ready) {
            const before = stills[output] ?? "";
            if (wp.paletteOutput === output || (before !== "" && palette === before))
                palette = p.path;
            if (wp.paletteOutput === output)
                wp.paletteOutput = "";
            stills[output] = p.path;
            moving[output] = Object.assign({}, moving[output], {
                poster: p.path
            });
        }
        wp.write({
            wallpapers: stills,
            paletteImage: palette,
            wallpaperMotion: moving
        });
    }
}
