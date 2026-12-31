// The playing cover's dominant color for the aura: ColorQuantizer on a local copy of the track's small image.
import QtQuick
import Quickshell
import Quickshell.Io

// ColorQuantizer only reads local files, so a remote cover (https) is
// fetched once into ~/.cache/isla/spotify/covers first; mock covers are
// file:// already. The tone is the most colorful of four median-cut
// buckets, black without an image: a "no tone" sentinel the aura and the
// panel's media card test (hsvValue 0), never drawn as a color.
Scope {
    id: tone

    // The cover url (file:// or https), "" for none.
    property string image: ""
    readonly property color color: image === "" || quantizer.colors.length === 0 ? "#000000" : pick(quantizer.colors)

    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/isla/spotify/covers" // i18n: not text
    property string localSource: ""

    // The bucket with the most chroma, nudged away from near black and near white.
    function pick(colors) {
        let best = colors[0];
        let bestScore = -1;
        for (const c of colors) {
            const chroma = Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b);
            const light = (Math.max(c.r, c.g, c.b) + Math.min(c.r, c.g, c.b)) / 2;
            const score = chroma + 0.25 * Math.min(light, 1 - light);
            if (score > bestScore) {
                best = c;
                bestScore = score;
            }
        }
        return best;
    }

    function cachePathOf(url) {
        const name = url.split("/").pop().replace(/[^A-Za-z0-9_.-]/g, "");
        return cacheDir + "/" + (name || "cover"); // i18n: not text
    }

    onImageChanged: {
        fetch.running = false;
        if (image === "" || image.indexOf("file://") === 0) {
            localSource = image;
            return;
        }
        const path = cachePathOf(image);
        fetch.target = path;
        fetch.command = ["sh", "-c", "mkdir -p \"$1\" && { [ -s \"$2\" ] || python3 -c 'import sys, urllib.request; urllib.request.urlretrieve(sys.argv[1], sys.argv[2])' \"$3\" \"$2\"; }", "sh", cacheDir, path, image]; // i18n: not text
        fetch.running = true;
    }

    Process {
        id: fetch

        property string target: ""

        onExited: code => {
            if (code === 0)
                tone.localSource = "file://" + target;
        }
    }

    ColorQuantizer {
        id: quantizer

        source: tone.localSource
        depth: 2
        rescaleSize: 32
    }
}
