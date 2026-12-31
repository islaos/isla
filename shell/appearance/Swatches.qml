pragma ComponentBehavior: Bound

// A palette's five swatches: 28 px squares, radius 8, 8 apart, each with a 1 px line ring.
import QtQuick
import qs.services.state

// HANDOFF slice 8. `colors` is five color strings (ThemePalette.swatches);
// while it is empty (a palette still loading) the squares stay on the fill.
Row {
    id: swatches

    property var colors: []

    spacing: 8

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTrId("appearance.swatches.paletteColors")

    Repeater {
        model: 5

        delegate: Rectangle {
            required property int index

            width: 28
            height: 28
            radius: 8
            color: swatches.colors[index] ?? Theme.fill
            border.width: 1
            border.color: Theme.line
        }
    }
}
