pragma Singleton

// Isla Viewer's native items (native/Native*.qml, Isla.Viewer), compiled once on first use; without the module the viewer says so instead of decoding anything itself.
import QtQuick
import Quickshell

// As VideoKit: nothing imports Isla.Viewer by name but the Native files,
// loaded here by URL, so a shell whose QML_IMPORT_PATH lacks isla-native
// still loads. A component that failed to load never reaches a Loader:
// the view checks `ok` first. The components are the singleton's
// children (else the garbage collector deletes them). Created on the
// first open, since only the open view reads them.
Singleton {
    id: root

    readonly property Component image: Qt.createComponent(Qt.resolvedUrl("NativeImage.qml"), Component.PreferSynchronous, root)
    readonly property Component video: Qt.createComponent(Qt.resolvedUrl("NativeVideo.qml"), Component.PreferSynchronous, root)
    readonly property Component port: Qt.createComponent(Qt.resolvedUrl("NativePort.qml"), Component.PreferSynchronous, root)
    readonly property Component minimap: Qt.createComponent(Qt.resolvedUrl("NativeMinimap.qml"), Component.PreferSynchronous, root)
    readonly property Component progress: Qt.createComponent(Qt.resolvedUrl("NativeProgress.qml"), Component.PreferSynchronous, root)
    readonly property bool ok: [image, video, port, minimap, progress].every(c => c !== null && c.status === Component.Ready)
    // The sandboxed player can run at all (its binary and bubblewrap are
    // there): ViewImage's constant `available`, read once from a bare one
    // made under a windowless Item (a QtObject parent would leave it
    // outside any scene, which Qt warns about).
    readonly property Item host: Item {}
    readonly property bool available: ok && probe(image.createObject(host))

    // `item` untyped: ViewImage is known here only through its URL.
    function probe(item) {
        const can = item?.available === true;
        item?.destroy();
        return can;
    }

    Component.onCompleted: {
        if (!ok)
            console.warn("isla: Isla Viewer is off (Isla.Viewer did not load): " + [image, video, port, minimap, progress].filter(c => c && c.status === Component.Error).map(c => c.errorString().trim()).join("; ")); // i18n: not text
    }
}
