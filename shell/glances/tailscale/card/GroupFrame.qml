// A group of the Tailscale card: rows stacked on the raised surface, radius 22, padding 8.
import QtQuick
import qs.services.state

// HANDOFF "Group" without its own reveal: the card's Section reveals it.
Item {
    id: frame

    default property alias rows: column.data

    width: parent ? parent.width : 0
    implicitHeight: column.implicitHeight + 16

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised
    }

    Column {
        id: column

        x: 8
        y: 8
        width: frame.width - 16
    }
}
