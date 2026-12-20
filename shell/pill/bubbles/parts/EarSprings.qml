// The ear's four springs: its offset behind the edge, scale, content ink and neck tether.
import QtQuick
import qs.ui

QtObject {
    id: springs

    required property var ear

    readonly property Spring o: Spring {
        target: springs.ear.phase === "out" && !springs.ear.reduced || !springs.ear.started ? springs.ear.hiddenAt : 0
        response: springs.ear.phase === "out" ? 0.38 : 0.42
        dampingFraction: springs.ear.phase === "out" ? 0.86 : 0.66
        epsilon: 0.05
    }
    readonly property Spring s: Spring {
        target: springs.ear.phase === "out" && !springs.ear.reduced ? 0.85 : springs.ear.started ? 1 : 0.8
        response: 0.34
        dampingFraction: 0.68
        epsilon: 0.002
    }
    readonly property Spring ink: Spring {
        response: springs.ear.phase === "out" ? 0.15 : 0.3
        dampingFraction: 0.9
        epsilon: 0.002
    }
    readonly property Spring tether: Spring {
        target: 1
        response: 0.5
        dampingFraction: 1
        epsilon: 0.002
    }
}
