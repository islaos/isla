// An inline error under a control: the alert glyph and a 12 px line in the danger colour, 8 apart, wrapping.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "States", error: says what happened and what to do. Hidden while
// `text` is empty; read out as an alert when it shows.
Row {
    id: line

    property string text

    width: parent ? parent.width : 0
    spacing: 8
    visible: text !== ""

    Accessible.role: Accessible.AlertMessage
    Accessible.name: text

    Glyph {
        anchors.verticalCenter: message.verticalCenter
        size: 16
        color: Theme.danger
        text: Theme.glyph.alert
    }
    Text {
        id: message

        width: line.width - 24
        wrapMode: Text.WordWrap
        text: line.text
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.danger
        renderType: Theme.textRendering
    }
}
