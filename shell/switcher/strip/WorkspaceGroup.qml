pragma ComponentBehavior: Bound

// One workspace in the switcher: its label, with the attention dot while it asks for attention, over its windows' thumbnails.
import QtQuick
import qs.services.state
import "../switcher.js" as Order

Column {
    id: group

    // The HyprlandWorkspace.
    property var workspace: null
    // {window, index}: index is the window's place in the Tab order.
    property var items: []
    property int selected: -1
    property bool capturing: false
    // The strip's span worth capturing, in the strip's coordinates (where
    // this group's x is).
    property real viewLeft: 0
    property real viewRight: 0

    readonly property bool attention: workspace !== null && (workspace.urgent || items.some(i => i.window && i.window.urgent))

    signal picked(var toplevel)

    Item {
        width: label.x + label.width
        height: label.implicitHeight + 8

        Text {
            id: label

            x: 8
            text: group.workspace ? Order.label(group.workspace) : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Rectangle {
            x: label.x + label.width + 8
            y: Math.round(label.y + (label.implicitHeight - height) / 2)
            width: 6
            height: 6
            radius: 3
            color: Theme.attention
            visible: group.attention
        }
    }

    Row {
        spacing: 8

        Repeater {
            model: group.items

            delegate: WindowThumb {
                required property var modelData

                toplevel: modelData.window
                selected: modelData.index === group.selected
                capturing: group.capturing
                inView: group.x + x + width > group.viewLeft && group.x + x < group.viewRight
                onPicked: group.picked(modelData.window)
            }
        }
    }
}
