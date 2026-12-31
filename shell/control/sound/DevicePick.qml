pragma ComponentBehavior: Bound

// The Sound page's device pick list: the devices of a group in a rounded panel that opens on the list spring, the current one with an accent check.
import QtQuick
import qs.control.parts
import qs.services.audio
import qs.services.state
import qs.ui

// Padding 4, radius 14, fill; rows radius 10, 48 high; its height on the
// list spring (0.3 / 0.82). `focusIndex` is the group's stop: the rows
// are stops 1 and up.
Item {
    id: pick

    property bool open: false
    property bool input: false
    property var nodes: []
    property var current: null
    property int focusIndex: -1

    signal chosen(var node)

    width: parent.width
    height: drop.value
    clip: true
    visible: height > 0.5

    Spring {
        id: drop

        target: pick.open ? panel.height + 8 : 0
        response: 0.3
        dampingFraction: 0.82
        epsilon: 0.5
        window: pick.Window.window
    }

    Rectangle {
        id: panel

        width: parent.width
        height: column.implicitHeight + 8
        radius: 14
        color: Theme.fill

        Accessible.role: Accessible.List
        Accessible.name: pick.input ? qsTrId("control.devicePick.input") : qsTrId("control.devicePick.output")

        Column {
            id: column

            x: 4
            y: 4
            width: parent.width - 8

            Repeater {
                model: pick.nodes

                delegate: ListRow {
                    required property var modelData
                    required property int index

                    compact: true
                    glyph: Theme.glyph[Audio.glyph(modelData, pick.input)]
                    title: Audio.name(modelData)
                    sub: Audio.detail(modelData, pick.input)
                    selected: modelData === pick.current
                    trail: selected ? Theme.glyph.check : ""
                    trailColor: Theme.accent
                    focused: pick.focusIndex === index + 1
                    onClicked: pick.chosen(modelData)
                }
            }
        }
    }
}
