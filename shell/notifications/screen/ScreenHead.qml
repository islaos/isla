// A full view's head on the island: a tinted badge, the title, a dim line and an optional back chevron.
import QtQuick
import qs.services.state
import qs.ui

// 48 tall, inset 4 on both sides (gestures mock `.x-head`): the badge is a
// 40 px accent tint disc, the title 16 bold, the line under it 12 dim.
// With `back`, a 32 px chevron at the right returns to where it came from.
Item {
    id: head

    property string glyph
    property string title
    property string sub
    property bool back: false
    property string backLabel: qsTrId("notifications.screenHead.back")

    signal backRequested

    implicitHeight: 48

    Rectangle {
        id: badge

        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        radius: 20
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            size: 19
            text: head.glyph
            color: Theme.accent
        }
    }

    Column {
        x: badge.x + badge.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: (head.back ? backButton.x - 12 : head.width - 4) - x
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: head.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(16)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: head.sub
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    CircleButton {
        id: backButton

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        visible: head.back
        diameter: 32
        glyphSize: 17
        label: head.backLabel
        // nf-md-chevron_left
        glyph: String.fromCodePoint(0xF0141)
        onClicked: head.backRequested()
    }
}
