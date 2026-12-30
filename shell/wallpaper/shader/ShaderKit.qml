pragma Singleton

// The shader wallpaper component (shader/NativeShader, Isla.Wallpaper), compiled once on first use; without the module, one warning and stills only.
import QtQuick
import Quickshell

// Nothing imports Isla.Wallpaper by name but NativeShader.qml, loaded here
// by URL (and video/'s two Native files, VideoKit's): a shell whose
// QML_IMPORT_PATH lacks isla-native still loads, the picker offers no
// shaders and a layer shows the still (a poster, or the image picked
// before). A component that failed to load never reaches a Loader (`ok`
// first). The component is the singleton's child: a parentless one is
// JavaScript's, which the garbage collector deletes once no script holds
// it, and a layer made later (a monitor plugged in) would find none.
Singleton {
    id: root

    readonly property Component effect: Qt.createComponent(Qt.resolvedUrl("NativeShader.qml"), Component.PreferSynchronous, root)
    readonly property bool ok: effect !== null && effect.status === Component.Ready

    Component.onCompleted: {
        if (!ok)
            console.warn("isla: shader wallpapers are off (Isla.Wallpaper did not load): " + (effect ? effect.errorString().trim() : "no component")); // i18n: not text
    }
}
