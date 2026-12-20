pragma ComponentBehavior: Bound

// Placeholders in the shape of the view while a folder is read: grid tiles or list rows with name bars.
import QtQuick
import qs.services.state
import qs.ui

// Ghosts breathe on a 1.6 s cycle so the folder does not jump when it
// lands. The ink is the theme's ink at 10%, which reads on dark and light.
Item {
    id: root

    // Grid tiles when true, list rows when false.
    property bool grid: false
    readonly property color ghost: Qt.alpha(Theme.ink, 0.1)
    readonly property int columns: Math.max(1, Math.floor(width / 138))
    readonly property real cellWidth: Math.floor(width / columns)
    readonly property var nameBars: [46, 70, 34, 58, 80, 40, 64, 52, 30]

    opacity: 0.6
    clip: true

    SequentialAnimation on opacity {
        running: root.visible
        loops: Animation.Infinite

        NumberAnimation {
            to: 1
            duration: 800
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0.6
            duration: 800
            easing.type: Easing.InOutSine
        }
    }

    Repeater {
        model: root.grid ? 10 : 0

        Item {
            id: tile

            required property int index

            x: (tile.index % root.columns) * root.cellWidth
            y: Math.floor(tile.index / root.columns) * 156 + 4
            width: root.cellWidth
            height: 156

            Rectangle {
                x: 14
                y: 6
                width: tile.width - 28
                height: Math.round((tile.width - 28) * 0.78)
                radius: 10
                color: root.ghost
            }
            Rectangle {
                x: tile.width * 0.25
                y: 6 + Math.round((tile.width - 28) * 0.78) + 12
                width: tile.width * 0.5
                height: 8
                radius: 4
                color: root.ghost
            }
        }
    }

    Repeater {
        model: root.grid ? 0 : 9

        Item {
            id: row

            required property int index

            y: 32 + row.index * 40
            width: root.width
            height: 40

            Rectangle {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                radius: 6
                color: root.ghost
            }
            Rectangle {
                x: 44
                anchors.verticalCenter: parent.verticalCenter
                width: (row.width - 44 - 96 - 116 - 16) * root.nameBars[row.index] / 100
                height: 8
                radius: 4
                color: root.ghost
            }
            Rectangle {
                x: row.width - 116 - 16 - width
                anchors.verticalCenter: parent.verticalCenter
                width: 40 + (row.index % 2) * 12
                height: 8
                radius: 4
                color: root.ghost
            }
            Rectangle {
                x: row.width - 16 - width
                anchors.verticalCenter: parent.verticalCenter
                width: 72
                height: 8
                radius: 4
                color: root.ghost
            }
        }
    }
}
