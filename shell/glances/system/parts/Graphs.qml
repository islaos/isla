pragma Singleton

// The System glance's graph component (graph/LiveGraph, Isla.Graph's Sparkline), compiled once when the first graph shows; without the module, one warning and no graphs.
import QtQuick
import Quickshell

// Nothing imports Isla.Graph by name but LiveGraph.qml, loaded here by
// URL: a shell whose QML_IMPORT_PATH lacks isla-native still loads, and
// the glance shows its numbers without lines (GraphSlot stays empty).
Singleton {
    id: root

    readonly property Component graph: Qt.createComponent(Qt.resolvedUrl("../graph/LiveGraph.qml"), Component.PreferSynchronous, root)
    readonly property bool ok: graph !== null && graph.status === Component.Ready

    Component.onCompleted: {
        if (!ok)
            console.warn("isla: the System glance draws no graphs (Isla.Graph did not load): " + (graph ? graph.errorString().trim() : "no component")); // i18n: not text
    }
}
