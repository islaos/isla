// One quiet line under the hero's when line: a small glyph and a text, in the accent for an invite.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: line

    property string glyph
    property string text
    property bool accent: false

    width: lineRow.implicitWidth
    height: visible ? 23 : 0

    Row {
        id: lineRow

        y: 5
        height: 18
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: line.glyph
            size: 14
            color: line.accent ? Theme.accent : Theme.inkFaint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: line.text
            font.family: Theme.font
            font.pointSize: Theme.pt(12.5)
            color: line.accent ? Theme.accent : Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
