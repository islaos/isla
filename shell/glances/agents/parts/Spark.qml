pragma ComponentBehavior: Bound

// The agents' activity glyph: an eight-ray star whose rays grow in sequence while it turns slowly.
import QtQuick
import qs.services.state
import qs.ui.wave

// The redesign prototype's star (kit.css .k-sp-star): eight rays 45
// degrees apart, each scaling between 0.42 and 1 in turn (a 1.2 s wave
// around the star) while the star turns once every 8 s. `active` false
// (or reduced motion) holds the rays at 0.75 and the turn. Laguna
// (accent) by default; callers pass Coral (Theme.attention) when an
// agent waits.
//
// A ray's scale is 0.42 + 0.58 * sin^2(PI * (t / 1.2 - i / 8)), a raised
// sine with the ray's phase, so each ray's Oscillator (Isla.Wave) writes
// it straight into the ray's Scale, and the turn is a WaveLoop on
// rotation: no script runs per frame, and both step on the star's own
// window's frames only (docs/qt.md, "The animation driver"). Both start
// over from 0 whenever the star starts moving. Without Isla.Wave the rays
// hold at 0.75 and the star does not turn.
Item {
    id: spark

    property real size: 12
    property color color: Theme.accent
    property bool active: true
    readonly property bool moving: active && visible && !Theme.reducedMotion

    implicitWidth: size
    implicitHeight: size

    WaveLoop {
        target: spark
        prop: "rotation"
        keys: [0, 360]
        durations: [8000]
        running: spark.moving
    }

    Repeater {
        model: 8

        delegate: Item {
            id: ray

            required property int index

            anchors.fill: parent
            rotation: index * 45

            // Owned by the ray; starts over from 0 on every start.
            Component.onCompleted: Waves.create(ray, {
                target: grow,
                property: "yScale",
                from: 0.42,
                to: 1,
                speed: 2 * Math.PI / 1.2,
                phase: -Math.PI * ray.index / 4 - Math.PI / 2,
                resume: false,
                window: Qt.binding(() => spark.Window.window),
                enabled: Qt.binding(() => spark.moving),
                running: Qt.binding(() => spark.moving)
            })

            Connections {
                target: spark

                function onMovingChanged() {
                    if (!spark.moving)
                        grow.yScale = 0.75;
                }
            }

            // A ray from 0.14 to 0.5 of the size out, growing from its
            // inner end.
            Rectangle {
                width: Math.max(1.4, spark.size * 0.13)
                height: spark.size * 0.36
                radius: width / 2
                x: (spark.size - width) / 2
                y: spark.size * 0.36 - height
                color: spark.color
                transform: Scale {
                    id: grow

                    origin.x: 0
                    origin.y: spark.size * 0.36
                    yScale: 0.75
                }
            }
        }
    }
}
