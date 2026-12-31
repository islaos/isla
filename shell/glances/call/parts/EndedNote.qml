// An ended live activity's note: a glyph, the bold title and ", N min" dim, for the 40 px row.
import QtQuick
import qs.services.state
import qs.ui

// "Call ended, 8 min" and "Meeting ended, 32 min" (SPEC 5):
// padding 0 18, gap 8, 13.5 px (in points at 96 dpi: pixelSize takes whole
// pixels), glyph 17.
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

        // A square em box, as the mock's glyph font: Nerd Font advances vary.
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            width: 17
            size: 17
            color: note.tint
            text: note.glyph
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.StyledText
            text: "<b>" + note.title + "</b><font color=\"" + Theme.inkDim + "\">, " + qsTrId("glances.endedNote.min").arg(note.minutes) + "</font>" // i18n: not text
            font.family: Theme.font
            font.pointSize: Theme.pt(13.5)
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }
}
