// One row of the Control center's "In use" group: the kind's glyph in its colour, "{app} is using the camera", "Since 13:52", and room for a trailing button.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "In use group": 52 high, the 20 px glyph in a 24 px column at
// 12, the title 14 bold and the since line 12 dim from 48, 4 apart, both
// eliding before the trailing button (12 from the right edge). Static:
// only the button reacts to the pointer.
Item {
    id: row

    property string glyph: ""
    property color tint: Theme.attention
    property string title: ""
    property string sub: ""
    // The trailing button, or null for none.
    default property alias trailing: trail.data

    width: parent ? parent.width : 0
    implicitHeight: 52

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        size: 20
        color: row.tint
        text: row.glyph
    }

    Column {
        x: 48
        anchors.verticalCenter: parent.verticalCenter
        width: trail.x - 12 - x
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            // The title holds a name the app chose: never markup.
            textFormat: Text.PlainText
            text: row.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: row.sub
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Normal
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Item {
        id: trail

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
