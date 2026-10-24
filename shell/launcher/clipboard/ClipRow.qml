// One clipboard item in the launcher: its mark, the content on one line (monospace for code), "Pinned, 2 min ago", and Pin and Delete on the selected or hovered row.
import QtQuick
import qs.services.clipboard
import qs.services.state
import qs.services.system
import qs.ui.motion

// HANDOFF slice 11: 56 high, radius 16 (the list draws the selected fill),
// padding 0 12, gap 12; the content 14 bold, or monospace 12 bold for
// code; the line 12 ink dim. Pin (`keptOpen`, the accent when pinned) and
// Delete (`deleteOutline`) show while the row is selected or hovered.
Item {
    id: row

    required property var modelData
    property bool current: false

    signal hovered
    signal clicked

    ClipMark {
        id: mark

        x: row.modelData.kind === "image" ? 4 : 12
        anchors.verticalCenter: parent.verticalCenter
        item: row.modelData
    }

    Column {
        x: 52
        anchors.verticalCenter: parent.verticalCenter
        width: buttons.x - 12 - x
        spacing: 4

        Text {
            readonly property bool code: row.modelData.kind === "code"

            width: parent.width
            elide: Text.ElideRight
            maximumLineCount: 1
            text: row.modelData.title
            textFormat: Text.PlainText
            font.family: code ? Theme.mono : Theme.font
            font.pixelSize: Theme.fs(code ? 12 : 14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: Clipboard.line(row.modelData, Clock.now.getTime())
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onMoved: row.hovered()
        onClicked: row.clicked()
    }

    Row {
        id: buttons

        x: parent.width - width - 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        opacity: row.current || mouse.hot ? 1 : 0
        enabled: opacity > 0

        ClipButton {
            glyph: Theme.glyph.keptOpen
            label: row.modelData.pinned ? "Unpin" : "Pin"
            lit: row.modelData.pinned
            onClicked: Clipboard.togglePin(row.modelData)
        }
        ClipButton {
            glyph: Theme.glyph.deleteOutline
            label: "Delete"
            onClicked: Clipboard.remove(row.modelData)
        }
    }
}
