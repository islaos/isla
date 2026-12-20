// A notification row's summary over its body, one line each, ending at `edge`.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: text

    property string summary
    property string body
    // The summary in dim ink (an earlier row at rest).
    property bool faded: false
    // Where the text must end (the row's x of the side column).
    property real edge: width

    Text {
        id: head

        width: text.edge - text.x - 10
        elide: Text.ElideRight
        text: text.summary
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: text.faded ? Theme.inkDim : Theme.ink
        renderType: Theme.textRendering
    }

    Text {
        anchors.top: head.bottom
        anchors.topMargin: 2
        width: head.width
        elide: Text.ElideRight
        maximumLineCount: 1
        text: text.body
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
