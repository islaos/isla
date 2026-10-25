pragma ComponentBehavior: Bound

// The playing equalizer on Spotify rows and the mini player: three accent bars, frozen low when paused.
import QtQuick
import qs.services.state

// Three 3 x 12 bars that bounce while `playing` (each its own period, eased
// out on the way up), and hold at 30% when paused or under reduced motion.
// Bars scale from their foot with a transform, so nothing re-lays out.
//
// Each bar's level is a triangle wave over its period, eased out cubic
// going up (0.25 to 1) and in cubic coming down, so it is two
// NumberAnimations on the Scale itself: no script runs per frame. A bar
// starts `offset` seconds into its wave, in its first rise (true of all
// three); OutCubic is self-similar, so the rest of that rise is OutCubic
// from the level there. Paused, the animations keep their place, as the
// clock they replace did.
Item {
    id: bars

    property bool playing: false
    property color color: Theme.accent

    readonly property bool moving: playing && visible && !Theme.reducedMotion
    // Set once the bars first move; the animations then only pause.
    property bool began: false

    implicitWidth: 13
    implicitHeight: 12

    onMovingChanged: began = began || moving
    Component.onCompleted: began = moving

    Repeater {
        model: [[0.62, 0], [0.81, 0.3], [0.54, 0.2]]

        delegate: Rectangle {
            id: bar

            required property var modelData
            required property int index
            readonly property int period: Math.round(modelData[0] * 1000)
            // Where in its first rise the bar starts, 0..1, and its level there.
            readonly property real lead: modelData[1] / modelData[0]
            readonly property real leadLevel: 0.25 + 0.75 * (1 - Math.pow(1 - lead, 3))

            x: index * 5
            width: 3
            height: 12
            radius: 1.5
            color: bars.color
            antialiasing: true

            transform: Scale {
                id: foot

                origin.y: 12
                yScale: 0.3
            }

            Connections {
                target: bars

                function onMovingChanged() {
                    if (!bars.moving)
                        foot.yScale = 0.3;
                }
            }

            SequentialAnimation {
                running: bars.began
                paused: running && !bars.moving

                NumberAnimation {
                    target: foot
                    property: "yScale"
                    from: bar.leadLevel
                    to: 1
                    duration: Math.round(bar.period * (1 - bar.lead))
                    easing.type: Easing.OutCubic
                }
                SequentialAnimation {
                    loops: Animation.Infinite

                    NumberAnimation {
                        target: foot
                        property: "yScale"
                        from: 1
                        to: 0.25
                        duration: bar.period
                        easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: foot
                        property: "yScale"
                        from: 0.25
                        to: 1
                        duration: bar.period
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}
