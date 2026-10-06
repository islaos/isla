// An ended live activity's note: a glyph, the bold title and ", N min" dim, for the 40 px row.
import QtQuick
import qs.services.state
import qs.ui

// "Chamada encerrada, 8 min" and "Reunião encerrada, 32 min" (SPEC 5):
// padding 0 18, gap 8, 13.5 px (13 here: Qt pixel sizes are whole), glyph 17.
Item {
    id: note

    property string glyph
    property color tint: Theme.inkDim
    property string title
    property int minutes: 0

    implicitWidth: line.implicitWidth + 36
    implicitHeight: 40

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 17
            color: note.tint
            text: note.glyph
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.StyledText
            text: "<b>" + note.title + "</b><font color=\"" + Theme.inkDim + "\">, " + note.minutes + " min</font>"
            font.family: Theme.font
            font.pixelSize: 13
            color: Theme.ink
            renderType: Text.NativeRendering
        }
    }
}
