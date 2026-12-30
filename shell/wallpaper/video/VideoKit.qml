pragma Singleton

// The video wallpaper's components (video/NativeVideo and NativeTile, Isla.Wallpaper), compiled once on first use, and the tiles' native parts made one per event loop turn; without the module or the player, videos are off with one warning.
import QtQuick
import Quickshell

// As ShaderKit: nothing imports Isla.Wallpaper's video types by name but
// the two Native files, loaded here by URL, so a shell whose
// QML_IMPORT_PATH lacks isla-native still loads. A component that failed
// to load never reaches a Loader (`ok` first). Both are the singleton's
// children, as ShaderKit's (else the garbage collector deletes them and a
// monitor plugged in later gets no video). The player itself is
// ISLA_WALLPAPER_PLAYER (modules/home.nix); without it the Videos source
// is hidden and a saved video shows its still.
Singleton {
    id: root

    readonly property bool player: (Quickshell.env("ISLA_WALLPAPER_PLAYER") ?? "") !== "" // i18n: not text
    readonly property Component video: player ? Qt.createComponent(Qt.resolvedUrl("NativeVideo.qml"), Component.PreferSynchronous, root) : null
    readonly property Component tile: player ? Qt.createComponent(Qt.resolvedUrl("NativeTile.qml"), Component.PreferSynchronous, root) : null
    readonly property bool ok: video !== null && video.status === Component.Ready && tile !== null && tile.status === Component.Ready
    // [{owner, parent, props, done}] waiting for their NativeTile.
    property var jobs: []

    // A video tile's native part (its check opens the file and reads the
    // cache), made on a later turn, one a turn: a search that brings six
    // new video tiles into view never builds all six checks in one turn.
    // `done(item)` gets it; `owner` cancels the job by going (cancel()).
    // A `var` array reads back as a copy: it changes by assignment only.
    function makeTile(owner, parent, props, done) {
        if (!ok)
            return;
        jobs = jobs.concat([
            {
                owner: owner,
                parent: parent,
                props: props,
                done: done
            }
        ]);
        if (jobs.length === 1)
            Qt.callLater(root.makeNext);
    }

    function cancel(owner) {
        jobs = jobs.filter(j => j.owner !== owner);
    }

    // One job, then the next on a later turn while any wait (Qt.callLater:
    // a 0 ms Timer can starve under the animation driver).
    function makeNext() {
        const job = jobs[0];
        jobs = jobs.slice(1);
        if (job)
            job.done(tile.createObject(job.parent, job.props));
        if (jobs.length > 0)
            Qt.callLater(root.makeNext);
    }

    Component.onCompleted: {
        if (!player)
            // i18n: not text
            console.warn("isla: video wallpapers are off (no ISLA_WALLPAPER_PLAYER)");
        else if (!ok)
            console.warn("isla: video wallpapers are off (Isla.Wallpaper did not load): " + (video ? video.errorString().trim() : "no component")); // i18n: not text
    }
}
