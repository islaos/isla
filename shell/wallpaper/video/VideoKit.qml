pragma Singleton

// The video wallpaper's components (video/NativeVideo and NativeTile, Isla.Wallpaper), compiled once on first use; without the module or the player, videos are off with one warning.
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

    readonly property bool player: (Quickshell.env("ISLA_WALLPAPER_PLAYER") ?? "") !== ""
    readonly property Component video: player ? Qt.createComponent(Qt.resolvedUrl("NativeVideo.qml"), Component.PreferSynchronous, root) : null
    readonly property Component tile: player ? Qt.createComponent(Qt.resolvedUrl("NativeTile.qml"), Component.PreferSynchronous, root) : null
    readonly property bool ok: video !== null && video.status === Component.Ready && tile !== null && tile.status === Component.Ready

    Component.onCompleted: {
        if (!player)
            console.warn("isla: video wallpapers are off (no ISLA_WALLPAPER_PLAYER)");
        else if (!ok)
            console.warn("isla: video wallpapers are off (Isla.Wallpaper did not load): " + (video ? video.errorString().trim() : "no component"));
    }
}
