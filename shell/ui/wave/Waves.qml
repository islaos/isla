pragma Singleton

// Isla.Wave's components (wave/NativeOscillator and NativeCycle), compiled once on first use; without the module, one warning and nothing loops.
import QtQuick
import Quickshell

// Nothing imports Isla.Wave by name but NativeOscillator.qml and
// NativeCycle.qml, loaded here by URL: a shell whose QML_IMPORT_PATH
// lacks isla-native still loads, and what would loop (the Spark, the
// waveform, every pulse) holds its rest pose. A component that failed to
// load is never instantiated (`ok` first).
Singleton {
    id: root

    readonly property Component oscillator: Qt.createComponent(Qt.resolvedUrl("NativeOscillator.qml"), Component.PreferSynchronous, root)
    readonly property Component cycle: Qt.createComponent(Qt.resolvedUrl("NativeCycle.qml"), Component.PreferSynchronous, root)
    readonly property bool ok: oscillator !== null && oscillator.status === Component.Ready && cycle !== null && cycle.status === Component.Ready

    // An Oscillator writing into `target`'s `property` with `props`, owned
    // by `parent`; null without the module.
    function create(parent, props) {
        return ok ? oscillator.createObject(parent, props) : null;
    }

    // A Cycle with `props`, owned by `parent`; null without the module.
    function createCycle(parent, props) {
        return ok ? cycle.createObject(parent, props) : null;
    }

    Component.onCompleted: {
        if (!ok) {
            const bad = oscillator && oscillator.status !== Component.Ready ? oscillator : cycle;
            console.warn("isla: nothing loops, the Spark, the waveform and the pulses hold still (Isla.Wave did not load): " + (bad ? bad.errorString().trim() : "no component"));
        }
    }
}
