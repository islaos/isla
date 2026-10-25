pragma ComponentBehavior: Bound

// The playing equalizer on Spotify rows and the mini player: three accent bars, frozen low when paused.
import QtQuick
import qs.services.state
import qs.ui.wave

// Three 3 x 12 bars that bounce while `playing` (each its own period, eased
// out on the way up), and hold at 30% when paused or under reduced motion.
// Bars scale from their foot with a transform, so nothing re-lays out.
//
// Each bar's level is a triangle wave over its period, eased out cubic
// going up (0.25 to 1) and in cubic coming down, a WaveLoop on the Scale
// itself: no script runs per frame, and only this window wakes. A bar
// starts `offset` seconds into its wave. Paused, it keeps its place.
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

            // Up 0.25 to 1 eased out, down eased in, each over the bar's
            // period, starting `offset` into the wave; paused in place.
            WaveLoop {
                target: foot
                prop: "yScale"
                keys: [0.25, 1, 0.25]
                durations: [bar.period, bar.period]
                easings: [Easing.OutCubic, Easing.InCubic]
                offset: Math.round(bar.modelData[1] * 1000)
                running: bars.began
                paused: !bars.moving
            }
        }
    }
}
