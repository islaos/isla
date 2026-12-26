// A widget's S form: a glyph over its value over what it is.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.ui

Column {
    id: stat

    property string glyph
    // A big number in the glyph's place (the calendar's day).
    property string figure
    property color glyphColor: Theme.ink
    property string value
    property string title

    anchors.centerIn: parent
    width: parent ? parent.width - 12 : 0
    spacing: 1

    Glyph {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: stat.figure === ""
        size: 18
        text: stat.glyph
        color: stat.glyphColor
    }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: stat.figure !== ""
        size: 22
        bold: true
        tnum: true
        text: stat.figure
    }

    Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        size: 13
        bold: true
        tnum: true
        text: stat.value
        textFormat: Text.PlainText
    }

    Label {
        width: parent.width
        visible: text !== ""
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        size: 11
        color: Theme.inkDim
        text: stat.title
        textFormat: Text.PlainText
    }
}
