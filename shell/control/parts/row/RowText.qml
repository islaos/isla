// The title over a dim line of a Control center row: both elide to one line; without a line, the title alone.
import QtQuick
import qs.services.state

Column {
    id: text

    property string title
    property string sub
    property color subColor: Theme.inkDim

    // Without a line, the title alone (a hidden Text still counts in
    // the Column's height, as in InfoRow).
    height: sub !== "" ? implicitHeight : Theme.fs(18)
    spacing: 4

    Text {
        width: parent.width
        height: Theme.fs(18)
        verticalAlignment: Text.AlignVCenter
        text: text.title
        textFormat: Text.PlainText
        maximumLineCount: 1
        elide: Text.ElideRight
        font.weight: Font.Bold
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        width: parent.width
        height: Theme.fs(16)
        verticalAlignment: Text.AlignVCenter
        visible: text.sub !== ""
        text: text.sub
        textFormat: Text.PlainText
        maximumLineCount: 1
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: text.subColor
        renderType: Theme.textRendering
    }
}
