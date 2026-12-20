// The Desk's empty state: a glyph in a soft disc, a title, a line on why, and the one action that fixes it.
import QtQuick
import qs.services.state
import qs.ui

// The kit's EmptyState (48 px disc, 15 bold title, 13 body at 1.45 line
// height, at most 260 wide, the action 16 below).
Column {
    id: empty

    property int glyphCode: 0
    property string title
    property string body
    property string action
    property string actionGlyph
    property bool danger: false

    signal activated

    spacing: 0

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 48
        height: 48
        radius: 24
        color: empty.danger ? Theme.dangerTint : Theme.fill

        Glyph {
            anchors.centerIn: parent
            text: String.fromCodePoint(empty.glyphCode)
            size: 22
            color: empty.danger ? Theme.danger : Theme.inkDim
        }
    }
    Item {
        width: 1
        height: 12
    }
    Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: empty.title
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Item {
        width: 1
        height: 4
        visible: empty.body !== ""
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, 260)
        visible: empty.body !== ""
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        lineHeight: 19
        lineHeightMode: Text.FixedHeight
        text: empty.body
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Item {
        width: 1
        height: 16
        visible: empty.action !== ""
    }
    DeskButton {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: empty.action !== ""
        text: empty.action
        glyph: empty.actionGlyph
        onClicked: empty.activated()
    }
}
