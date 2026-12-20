// A group with nothing in it: a dim glyph, a bold title and a line saying what to try, centered.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

// the Wi-Fi scan with no networks in range. An `actionText` adds a small
// quiet button under it that fires `acted`.
Column {
    id: note

    property string glyph
    property string title
    property string body
    property string actionText

    signal acted

    width: parent ? parent.width : 0
    topPadding: 12
    bottomPadding: 16
    spacing: 4

    Accessible.role: Accessible.StaticText
    Accessible.name: title + ". " + body

    Glyph {
        anchors.horizontalCenter: parent.horizontalCenter
        size: 24
        text: note.glyph
        color: Theme.inkFaint
    }
    Text {
        width: parent.width - 24
        x: 12
        horizontalAlignment: Text.AlignHCenter
        text: note.title
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        width: parent.width - 24
        x: 12
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: note.body
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    PillButton {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: note.actionText !== ""
        small: true
        glyph: Theme.glyph.reload
        text: note.actionText
        onClicked: note.acted()
    }
}
