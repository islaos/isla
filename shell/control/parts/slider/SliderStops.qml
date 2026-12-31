pragma ComponentBehavior: Bound

// The dots under a stepped slider's track, one per stop.
import QtQuick
import qs.services.state

Repeater {
    id: stops

    property int steps: 0
    // The track's left edge and length, and where the dots stand.
    property real from: 0
    property real length: 0
    property real level: 0

    model: stops.steps > 0 ? stops.steps + 1 : 0

    delegate: Rectangle {
        required property int index

        x: stops.from + stops.length * index / stops.steps - 1.5
        y: stops.level
        width: 3
        height: 3
        color: Theme.inkFaint
    }
}
