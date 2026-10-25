pragma Singleton

// The Oscillator component (wave/NativeOscillator, Isla.Wave), compiled once on first use; without the module, one warning and still waves.
import QtQuick
import Quickshell

// Nothing imports Isla.Wave by name but NativeOscillator.qml, loaded here
// by URL: a shell whose QML_IMPORT_PATH lacks isla-native still loads, and
// what would move (the Spark's rays, the waveform's bars) holds still. A
// component that failed to load is never instantiated (`ok` first).
Singleton {
    id: root

    readonly property Component oscillator: Qt.createComponent(Qt.resolvedUrl("NativeOscillator.qml"), Component.PreferSynchronous)
    readonly property bool ok: oscillator !== null && oscillator.status === Component.Ready

    // An Oscillator writing into `target`'s `property` with `props`, owned
    // by `parent`; null without the module.
    function create(parent, props) {
        return ok ? oscillator.createObject(parent, props) : null;
    }

    Component.onCompleted: {
        if (!ok)
            console.warn("isla: the Spark and the waveform hold still (Isla.Wave did not load): " + (oscillator ? oscillator.errorString().trim() : "no component"));
    }
}
