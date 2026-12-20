// The RSVP footer's quote of the note already sent.
import QtQuick
import qs.services.state
import qs.ui
import "../../compose/glyphs.js" as G

Row {
    id: sent

    required property var host

    visible: !sent.host.noteOpen && sent.host.sentNote !== ""
    width: parent.width
    spacing: 6

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        text: G.text
        size: 13
        color: Theme.inkFaint
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 20
        text: "\"" + sent.host.sentNote + "\""
        elide: Text.ElideRight
        font.family: Theme.font
        font.pointSize: Theme.pt(12.5)
        font.italic: true
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
