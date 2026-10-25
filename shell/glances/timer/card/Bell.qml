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
    // The pulse animates the ring's margins, border and opacity directly
    // (alpha 0.55 times 1 to 0), so no script runs per frame.
    readonly property bool moving: ringing && visible && !Theme.reducedMotion

    implicitWidth: size
    implicitHeight: size

    // The box-shadow pulse: a ring outside the disc, 0 to 6 px wide, fading.
    Item {
        anchors.centerIn: parent
        width: bell.size
        height: bell.size
        visible: bell.disc && bell.moving

        Rectangle {
            id: ring

            anchors.fill: parent
            // Qt clamps a radius to half the smaller side: a circle at any size.
            radius: 1000
            color: "transparent"
            border.width: 0
            border.color: Qt.alpha(Theme.accent, 0.55)
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: bell.disc && bell.tint ? Theme.accentTint : "transparent"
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
            ring.anchors.margins = 0;
            ring.border.width = 0;
            ring.opacity = 1;
            glyph.rotation = 0;
        }

        ParallelAnimation {
            BellPulse {
                ringItem: ring
                rising: true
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
            BellPulse {
                ringItem: ring
                rising: false
            }
            NumberAnimation {
                target: glyph
                property: "rotation"
                to: 0
                duration: 165
            }
        }
    }

    // Half the pulse, 550 ms InOutSine: the ring out to 6 px and faded
    // (`rising`), or back.
    component BellPulse: ParallelAnimation {
        id: half

        required property Item ringItem
        required property bool rising

        NumberAnimation {
            target: half.ringItem
            property: "anchors.margins"
            from: half.rising ? 0 : -6
            to: half.rising ? -6 : 0
            duration: 550
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: half.ringItem
            property: "border.width"
            from: half.rising ? 0 : 6
            to: half.rising ? 6 : 0
            duration: 550
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: half.ringItem
            property: "opacity"
            from: half.rising ? 1 : 0
            to: half.rising ? 0 : 1
            duration: 550
            easing.type: Easing.InOutSine
        }
    }
}
