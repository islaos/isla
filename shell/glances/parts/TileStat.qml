// A widget's S form: a glyph over its value over what it is.
import QtQuick
import qs.services.state
import qs.ui

Column {
    id: stat

    property string glyph
    property color glyphColor: Theme.ink
    property string value
    property string title

    anchors.centerIn: parent
    width: parent ? parent.width - 12 : 0
    spacing: 1

    Glyph {
        anchors.horizontalCenter: parent.horizontalCenter
        size: 18
        text: stat.glyph
        color: stat.glyphColor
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
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        size: 11
        color: Theme.inkDim
        text: stat.title
        textFormat: Text.PlainText
    }
}
