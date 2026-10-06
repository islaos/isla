pragma ComponentBehavior: Bound

// The playing equalizer on Spotify rows and the mini player: three accent bars, frozen low when paused.
import QtQuick
import qs.services.state

// Three 3 x 12 bars that bounce while `playing` (each its own period, eased
// out on the way up), and hold at 30% when paused or under reduced motion.
// Bars scale from their foot with a transform, so nothing re-lays out.
Item {
    id: bars

    property bool playing: false
    property color color: Theme.accent

    readonly property bool moving: playing && visible && !Theme.reducedMotion
    // Seconds on the bars' clock; advances only while moving.
    property real t: 0

    implicitWidth: 13
    implicitHeight: 12

    // Directed progress of an alternating cycle, eased out cubic, as 0.25..1.
    function level(period, offset) {
        const cycle = (t + offset) / period;
        const p = cycle - Math.floor(cycle);
        const d = Math.floor(cycle) % 2 === 0 ? p : 1 - p;
        return 0.25 + 0.75 * (1 - Math.pow(1 - d, 3));
    }

    FrameAnimation {
        running: bars.moving
        onTriggered: bars.t += frameTime
    }

    Repeater {
        model: [[0.62, 0], [0.81, 0.3], [0.54, 0.2]]

        delegate: Rectangle {
            id: bar

            required property var modelData
            required property int index

            x: index * 5
            width: 3
            height: 12
            radius: 1.5
            color: bars.color
            antialiasing: true

            transform: Scale {
                origin.y: 12
                yScale: bars.moving ? bars.level(bar.modelData[0], bar.modelData[1]) : 0.3
            }
        }
    }
}
