// A meeting row's two lines: the title after a 7 px dot in the calendar's colour (14 bold), and a dim line under it (12).
import QtQuick
import qs.services.state

// Mock .f-two: gap 1; the title line keeps 6 px between dot and title.
// `sub` may be styled text (the late line in danger).
Column {
    id: lines

    property string title
    property string sub
    property bool dot: true

    spacing: 1

    Row {
        spacing: 6

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: lines.dot
            width: 7
            height: 7
            radius: 3.5
            color: LiveMeeting.tone
        }
        Text {
            text: lines.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }
    Text {
        textFormat: Text.StyledText
        text: lines.sub
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
