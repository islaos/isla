// One row of the box pane: glyph, name and count, a category indented under Inbox; as a rail, the glyph alone with an unread dot.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

Rectangle {
    id: row

    // A box-items.js row.
    required property var item
    property bool selected: false
    property bool rail: false
    readonly property bool category: item.kind === "category"
    // Drafts counts its total, the rest their unread.
    readonly property bool unreadCount: item.count > 0 && item.box !== "drafts"

    signal clicked

    height: rail ? 38 : category ? 30 : 32
    radius: height / 2
    color: selected ? Theme.fillHover : mouse.containsMouse ? Theme.fill : Qt.alpha(Theme.fill, 0)

    Accessible.role: Accessible.Button
    Accessible.name: item.name + (item.count > 0 ? ", " + item.count : "")

    Glyph {
        id: icon

        x: row.rail ? (row.width - width) / 2 : row.category ? 26 : 10
        width: 20
        anchors.verticalCenter: parent.verticalCenter
        text: row.item.glyph
        size: row.rail ? 18 : row.category ? 14 : 16
        color: row.selected ? Theme.accent : Theme.inkDim
    }

    Rectangle {
        x: icon.x + icon.width - 3
        y: 7
        width: 7
        height: 7
        radius: 3.5
        color: Theme.accent
        visible: row.rail && row.unreadCount
    }

    Text {
        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: count.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        visible: !row.rail
        text: row.item.name
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(row.category ? 12.5 : 13)
        font.weight: row.selected || (row.unreadCount && !row.category) ? Font.Bold : Font.Normal
        color: row.selected ? Theme.ink : row.category ? Theme.inkDim : Theme.ink
        renderType: Theme.textRendering
    }

    Text {
        id: count

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: !row.rail && row.item.count > 0
        text: row.item.count > 9999 ? "9999+" : String(row.item.count)
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(11.5)
        font.weight: row.unreadCount ? Font.Bold : Font.Normal
        font.features: {
            "tnum": 1
        }
        color: row.unreadCount && row.selected ? Theme.accent : Theme.inkFaint
        renderType: Theme.textRendering
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}
