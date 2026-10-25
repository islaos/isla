pragma Singleton

// Video wallpapers: which sources are videos, the decoder and the 30 fps cap (state.json), and the videos that cannot play this session, with why.
import QtQuick
import Quickshell
import qs.services.state

// A video is a file the sandboxed isla-wallpaper-player decodes
// (docs/wallpaper/README.md, "Videos"); its source in wallpaperMotion is
// its absolute path. `broken` holds the ones a layer gave up on (the
// player's error, or Isla's own checks), so the layer shows the still
// instead, until the island restarts or the video is picked again.
Singleton {
    id: root

    readonly property var decoders: ["auto", "gpu", "cpu"]
    readonly property string decoder: decoders.includes(IslaState.saved.wallpaperVideoDecoder) ? IslaState.saved.wallpaperVideoDecoder : "auto"
    readonly property bool cap30: IslaState.saved.wallpaperVideoCap === true
    // {source: {error, limit}}, this session only.
    property var broken: ({})

    // An absolute path ending in .mp4, .webm or .mkv.
    function isVideo(source) {
        const s = String(source ?? "");
        return s.startsWith("/") && /\.(mp4|webm|mkv)$/i.test(s);
    }

    function markBroken(source, error, limit) {
        if (!source || broken[source]?.error === error)
            return;
        broken = Object.assign({}, broken, {
            [source]: {
                error: error,
                limit: limit ?? ""
            }
        });
    }

    // A new pick tries it again.
    function forget(source) {
        if (!broken[source])
            return;
        const next = Object.assign({}, broken);
        delete next[source];
        broken = next;
    }

    function setDecoder(value) {
        if (decoders.includes(value))
            Wallpaper.write({
                wallpaperVideoDecoder: value
            });
    }

    function setCap30(on) {
        Wallpaper.write({
            wallpaperVideoCap: on
        });
    }
}
