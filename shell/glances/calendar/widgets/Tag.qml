// An outlined tag: "invite" in the accent, "overlap" in danger (mock .cc-tag, .cg-inv).
import QtQuick
import qs.services.state

// The card's tag is 18 tall, radius 9, padding 0 6, 11 px; the glance's
// (`glance`) is 11.5 px, radius 8, padding 1 6. The outline is the tone
// at 0.5 (danger at 0.4).
Item {
    id: tag

    property string text
    property color tone: Theme.accent
    property real lineAlpha: 0.5
    property bool glance: false

    implicitWidth: label.implicitWidth + 12
    implicitHeight: glance ? label.implicitHeight + 2 : 18

    Rectangle {
        anchors.fill: parent
        radius: tag.glance ? 8 : 9
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(tag.tone, tag.lineAlpha)
    }

    CalText {
        id: label

        anchors.centerIn: parent
        size: tag.glance ? 11.5 : 11
        color: tag.tone
        text: tag.text
    }
}
