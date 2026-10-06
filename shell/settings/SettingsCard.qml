// A group of settings on the island's settings card: rows on a raised card, radius 22, padding 6.
import QtQuick
import qs.services.state
import qs.ui

// Gestures mock `.f-set-card`, revealed with the card's stagger (from
// 0.97). Rows stack 2 apart.
Reveal {
    id: card

    default property alias rows: column.data

    width: parent ? parent.width : 0
    height: column.implicitHeight + 12
    fromScale: 0.97

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised
    }

    Column {
        id: column

        x: 6
        y: 6
        width: card.width - 12
        spacing: 2
    }
}
