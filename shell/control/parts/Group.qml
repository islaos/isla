// A Control center group: rows on a raised card, radius 22, padding 8, revealed with the page's stagger.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "Group": padding 8, radius 22, `raised`, children stacked with
// no gap; `ring` draws a 1 px ring inside its edge ("In use":
// `attentionTint`). Revealed from 0.96 when its page shows, `delay` after.
Reveal {
    id: group

    default property alias rows: column.data
    property color ring: "transparent"

    width: parent ? parent.width : 0
    height: column.implicitHeight + 16
    fromScale: 0.96

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised
        border.width: group.ring.a > 0 ? 1 : 0
        border.color: group.ring
    }

    Column {
        id: column

        x: 8
        y: 8
        width: group.width - 16
    }
}
