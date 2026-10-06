// The ringing bell: an accent tinted disc that pulses, its glyph dinging (static under reduced motion).
import QtQuick
import qs.services.state
import qs.ui

// Mock .f-bell: 36 px disc at the accent 18 %, a 6 px accent ring pulsing
// out every 1.1 s, the bell glyph swinging 14, -12, 6 degrees. `disc`
// false keeps only the glyph (the timer card's ring face).
Item {
    id: bell

    property bool ringing: true
    property bool disc: true
    // The 18 % accent fill of the disc; off, only the pulse ring shows.
    property bool tint: true
    property bool glyphShown: true
    property real size: 36
    property real glyphSize: 19
    // 0..1 along the pulse.
    property real pulse: 0
    readonly property bool moving: ringing && !Theme.reducedMotion

    implicitWidth: size
    implicitHeight: size

    // The box-shadow pulse: a ring outside the disc, 0 to 6 px wide, fading.
    Rectangle {
        anchors.centerIn: parent
        width: bell.size + 12 * bell.pulse
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 6 * bell.pulse
        border.color: Qt.alpha(Theme.accent, 0.55 * (1 - bell.pulse))
        visible: bell.disc && bell.moving && bell.pulse > 0.01
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: bell.disc && bell.tint ? Qt.alpha(Theme.accent, 0.18) : "transparent"
        border.width: bell.disc && bell.tint && bell.ringing && Theme.reducedMotion ? 2 : 0
        border.color: Theme.accent

        Glyph {
            id: glyph

            anchors.centerIn: parent
            size: bell.glyphSize
            color: Theme.accent
            text: String.fromCodePoint(0xF009E)
            visible: bell.glyphShown
            transformOrigin: Item.Top
        }
    }

    SequentialAnimation {
        running: bell.moving
        loops: Animation.Infinite
        onStopped: {
            bell.pulse = 0;
            glyph.rotation = 0;
        }

        ParallelAnimation {
            NumberAnimation {
                target: bell
                property: "pulse"
                from: 0
                to: 1
                duration: 550
                easing.type: Easing.InOutSine
            }
            SequentialAnimation {
                NumberAnimation {
                    target: glyph
                    property: "rotation"
                    to: 14
                    duration: 165
                }
                NumberAnimation {
                    target: glyph
                    property: "rotation"
                    to: -12
                    duration: 165
                }
                NumberAnimation {
                    target: glyph
                    property: "rotation"
                    to: 6
                    duration: 165
                }
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: bell
                property: "pulse"
                to: 0
                duration: 550
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: glyph
                property: "rotation"
                to: 0
                duration: 165
            }
        }
    }
}
