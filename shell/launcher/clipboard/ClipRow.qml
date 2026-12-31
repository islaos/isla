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

    // The clipboard item (Clipboard.items' record), looked up by the row's key.
    required property var entry
    property bool current: false

    signal hovered
    signal clicked
    // A right click, at (`x`, `y`) in the row.
    signal menuRequested(real x, real y)

    ClipMark {
        id: mark

        x: row.entry.kind === "image" ? 4 : 12
        anchors.verticalCenter: parent.verticalCenter
        item: row.entry
    }

    Column {
        x: 52
        anchors.verticalCenter: parent.verticalCenter
        width: buttons.x - 12 - x
        spacing: 4

        Text {
            readonly property bool code: row.entry.kind === "code"

            width: parent.width
            elide: Text.ElideRight
            maximumLineCount: 1
            text: Clipboard.title(row.entry)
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
            text: Clipboard.line(row.entry, Clock.now.getTime())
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
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onMoved: row.hovered()
        onClicked: mouse => mouse.button === Qt.RightButton ? row.menuRequested(mouse.x, mouse.y) : row.clicked()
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
            label: row.entry.pinned ? qsTrId("launcher.clipRow.unpin") : qsTrId("launcher.clipRow.pin")
            lit: row.entry.pinned
            onClicked: Clipboard.togglePin(row.entry)
        }
        ClipButton {
            glyph: Theme.glyph.deleteOutline
            label: qsTrId("launcher.clipRow.delete")
            onClicked: Clipboard.remove(row.entry)
        }
    }
}
