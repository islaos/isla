// A widget's Wide form: a glyph, a value over what it says, and room for controls at the right.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.ui

Item {
    id: line

    property string glyph
    property color glyphColor: Theme.ink
    property string title
    property string sub
    default property alias controls: trailing.data

    Glyph {
        id: lead

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: line.glyph !== ""
        size: 20
        text: line.glyph
        color: line.glyphColor
    }

    Column {
        x: lead.visible ? lead.x + lead.width + 8 : 12
        anchors.verticalCenter: parent.verticalCenter
        width: trailing.x - x - 8
        spacing: 1

        Label {
            width: parent.width
            elide: Text.ElideRight
            size: 13
            bold: true
            text: line.title
            textFormat: Text.PlainText
        }

        Label {
            width: parent.width
            elide: Text.ElideRight
            size: 11
            color: Theme.inkDim
            text: line.sub
            textFormat: Text.PlainText
        }
    }

    Row {
        id: trailing

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
    }
}
