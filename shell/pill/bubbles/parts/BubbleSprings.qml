// A bubble's nine springs: its pose (x, y, scale, visibility, ink, tether) and its size (width, height, radius).
import QtQuick
import qs.ui

QtObject {
    id: springs

    required property var owner

    readonly property Spring xs: Spring {
        target: springs.owner.mode === "fly" ? springs.owner.slotX : springs.owner.sinking ? springs.owner.host.cx - springs.bw.value / 2 : springs.owner.xHold
        response: 0.42
        dampingFraction: 0.66
        epsilon: 0.05
    }
    readonly property Spring ys: Spring {
        target: springs.owner.mode === "bud" || springs.owner.mode === "drag" ? springs.owner.yHold : 0
        response: 0.4
        dampingFraction: 0.78
        epsilon: 0.05
    }
    readonly property Spring ss: Spring {
        target: springs.owner.mode === "bud" ? springs.owner.sHold : springs.owner.mode === "drag" ? 1.04 : springs.owner.mode === "merge" ? 0.55 : springs.owner.mode === "retract" ? 0.6 : 1
        response: 0.34
        dampingFraction: 0.68
        epsilon: 0.002
    }
    readonly property Spring vis: Spring {
        target: springs.owner.mode === "bud" || springs.owner.mode === "drag" || !springs.owner.host.hidden ? 1 : 0
        response: 0.26
        dampingFraction: 0.92
        epsilon: 0.002
    }
    readonly property Spring ink: Spring {
        target: springs.owner.mode === "bud" ? springs.owner.inkHold : springs.owner.sinking ? 0 : 1
        response: 0.3
        dampingFraction: 0.9
        epsilon: 0.002
    }
    readonly property Spring tether: Spring {
        target: springs.owner.mode === "bud" || springs.owner.mode === "drag" ? springs.owner.tHold : springs.owner.sinking ? 1 : 0
        response: 0.5
        dampingFraction: 1
        epsilon: 0.002
    }
    // Its own size: grows into the card with the island's growing pairs,
    // back with the shrinking ones.
    readonly property Spring bw: Spring {
        target: springs.owner.cardOn && springs.owner.cardItem ? springs.owner.cardItem.implicitWidth : springs.owner.miniW
        response: springs.owner.cardOn ? 0.44 : 0.38
        dampingFraction: springs.owner.cardOn ? 0.74 : 0.86
        epsilon: 0.05
    }
    readonly property Spring bh: Spring {
        target: springs.owner.cardOn && springs.owner.cardItem ? springs.owner.cardItem.implicitHeight : 32
        response: springs.owner.cardOn ? 0.5 : 0.4
        dampingFraction: springs.owner.cardOn ? 0.72 : 0.88
        epsilon: 0.05
    }
    readonly property Spring br: Spring {
        target: springs.owner.cardOn && springs.owner.cardItem ? springs.owner.cardItem.radius : 16
        response: 0.42
        dampingFraction: 0.9
        epsilon: 0.05
    }
}
