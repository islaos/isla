pragma ComponentBehavior: Bound

// The download of a result into the wallpaper folder, then set as the wallpaper on the output that was the target when it started.
import QtQuick
import qs.services.core
import qs.services.wallpaper
import "words.js" as Words

QtObject {
    id: root

    // The Wallhaven singleton: its results, target and busy id.
    required property var wh

    // Downloads row `index` into the wallpaper folder; `apply` then sets
    // it on the target of that moment, unless Isla's wallpaper is off.
    function download(index, apply) {
        const item = wh.results.get(index);
        if (!item || wh.busy !== "")
            return;
        const output = wh.target;
        wh.busy = item.wallpaper;
        IslaSystem.request("wallhavenDownload", {
            wallpaper: item.wallpaper,
            dir: Wallpaper.dir
        }, (ok, result) => {
            wh.busy = "";
            if (ok)
                root.downloaded(result.path, apply, output);
            else
                wh.notice(Words.downloadError(result));
        });
    }

    function downloaded(path, apply, output) {
        Wallpaper.refresh();
        const saved = "Saved to " + Wallpaper.dirLabel;
        if (!apply)
            wh.notice(saved);
        else if (!Wallpaper.enabled)
            wh.notice(saved + ". Isla's wallpaper is off, so it was not set.");
        else if (Wallpaper.set(path, output))
            wh.notice(("Wallpaper set " + Words.where(output, Wallpaper.outputs.length)).trim());
        else
            wh.notice(saved + ". The monitor it was for is gone, so it was not set.");
    }
}
