// A launcher mode's empty or failed state: one dim sentence that says what to do next.
import QtQuick
import qs.services.state

// HANDOFF "empty": 13 ink dim, line height 1.5, 8 above, 12 at the sides,
// 8 below; wraps rather than elides.
Item {
    id: note

    property alias text: label.text

    implicitHeight: label.implicitHeight + 16

    Text {
        id: label

        x: 12
        y: 8
        width: note.width - 24
        wrapMode: Text.Wrap
        lineHeight: 1.5
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
