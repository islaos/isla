pragma ComponentBehavior: Bound

// The agents' activity glyph: an eight-ray star whose rays grow in sequence while it turns slowly.
import QtQuick
import qs.services.state

// The redesign prototype's star (kit.css .k-sp-star): eight rays 45
// degrees apart, each scaling between 0.42 and 1 in turn (a 1.2 s wave
// around the star) while the star turns once every 8 s. `active` false
// (or reduced motion) holds the rays at 0.75 and the turn. Laguna
// (accent) by default; callers pass Coral (Theme.attention) when an
// agent waits.
Item {
    id: spark

    property real size: 12
    property color color: Theme.accent
    property bool active: true
    property real phase: 0
    readonly property bool moving: active && visible && !Theme.reducedMotion

    implicitWidth: size
    implicitHeight: size

    NumberAnimation on phase {
        from: 0
        to: 1
        duration: 1200
        loops: Animation.Infinite
        running: spark.moving
    }

    RotationAnimation on rotation {
        from: 0
        to: 360
        duration: 8000
        loops: Animation.Infinite
        running: spark.moving
    }

    Repeater {
        model: 8

        delegate: Item {
            id: ray

            required property int index
            // How far the wave is past this ray, 0..1.
            readonly property real lag: (spark.phase - index / 8 + 1) % 1
            readonly property real grow: spark.moving ? 0.42 + 0.58 * Math.pow(Math.sin(Math.PI * lag), 2) : 0.75

            anchors.fill: parent
            rotation: index * 45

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
                    origin.x: 0
                    origin.y: spark.size * 0.36
                    yScale: ray.grow
                }
            }
        }
    }
}
