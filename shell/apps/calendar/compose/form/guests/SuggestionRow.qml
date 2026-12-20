pragma ComponentBehavior: Bound

// One suggestion: avatar (or a glyph), name and address in a 38 px row.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import qs.ui.motion

Rectangle {
    id: row

    property string name
    property string email
    property string glyph
    property bool lit: false

    signal clicked

    height: Math.max(38, texts.implicitHeight + 8)
    radius: 10
    color: lit || mouse.hot ? Theme.fillHover : "transparent"

    Avatar {
        id: avatar

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        visible: row.glyph === ""
        name: row.name
        size: 22
    }
    Glyph {
        x: 8
        width: 22
        anchors.verticalCenter: parent.verticalCenter
        visible: row.glyph !== ""
        text: row.glyph
        size: 16
        color: Theme.inkDim
    }
    Column {
        id: texts

        x: 40
        width: parent.width - 48
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: row.name
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: row.email
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}
