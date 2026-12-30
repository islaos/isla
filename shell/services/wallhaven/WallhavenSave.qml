pragma ComponentBehavior: Bound

// The download of a result into the wallpaper folder, then set as the wallpaper on the output that was the target when it started.
import QtQuick
import qs.services.core
import qs.services.wallpaper
import "words.js" as Words
import "../i18n/fill.js" as Fill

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
        const saved = Fill.fill(qsTr("Saved to %1"), [Wallpaper.dirLabel]);
        if (!apply)
            wh.notice(saved);
        else if (!Wallpaper.enabled)
            wh.notice(Fill.fill(qsTr("Saved to %1. Isla's wallpaper is off, so it was not set."), [Wallpaper.dirLabel]));
        else if (Wallpaper.set(path, output))
            wh.notice(Words.wallpaperSet(output, Wallpaper.outputs.length));
        else
            wh.notice(Fill.fill(qsTr("Saved to %1. The monitor it was for is gone, so it was not set."), [Wallpaper.dirLabel]));
    }
}
