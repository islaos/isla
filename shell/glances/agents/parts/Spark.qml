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
//
// Qt's animation clock ticks for every monitor's frames together (about
// 395 times a second with the desk's 155 and 240 Hz, docs/qt.md "The
// animation driver"), so an animation on `phase` would recompute the
// rays on every monitor's frames. The wave and the turn are read from
// the clock once per frame of the star's own window instead, just before
// it is drawn: the same values at the same moments, and nothing while
// that window draws nothing (its monitor off). Like the animations it
// replaces, both start over from 0 whenever the star starts moving.
Item {
    id: spark

    property real size: 12
    property color color: Theme.accent
    property bool active: true
    property real phase: 0
    readonly property bool moving: active && visible && !Theme.reducedMotion

    implicitWidth: size
    implicitHeight: size

    // Only keeps the clock and the window's frames going; read on each frame.
    FrameAnimation {
        id: clock

        running: spark.moving
    }

    Connections {
        target: spark.Window.window
        enabled: spark.moving

        function onAfterAnimating() {
            const t = clock.elapsedTime;
            spark.phase = t / 1.2 % 1;
            spark.rotation = t / 8 % 1 * 360;
        }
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
