// A group of settings in the Island page: an optional caption over rows on a raised card, radius 22, padding 6.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

// Mock `Group` (label, then lines), revealed with the card's stagger (from
// 0.97). Rows stack 2 apart; `label` is the caption, empty for none.
Reveal {
    id: card

    default property alias rows: column.data
    property string label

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

        Caption {
            visible: card.label !== ""
            text: card.label
        }
    }
}
