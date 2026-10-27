// Why the well shows nothing: the native module missing, or the error the picture's or the video's player reported, as a glyph, a title and a line centred in the well.
import QtQuick
import qs.services.state
import qs.ui

// `title` 15 bold, `line` 12 dim (wrapped, at most 420 wide), under
// the `fileAlert` glyph 32 in `inkDim`. Hidden while `title` is empty.
Column {
    id: message

    property string title
    property string line

    visible: title !== ""
    spacing: 8

    Accessible.role: Accessible.AlertMessage
    Accessible.name: title + ". " + line

    Glyph {
        anchors.horizontalCenter: parent.horizontalCenter
        size: 32
        color: Theme.inkDim
        text: Theme.glyph.fileAlert
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(implicitWidth, 420)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: message.title
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(implicitWidth, 420)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        visible: text !== ""
        text: message.line
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
