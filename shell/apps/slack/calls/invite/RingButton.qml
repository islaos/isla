// A solid round call button (Decline red, Join green) that brightens on hover and dips when pressed.
import QtQuick
import qs.ui

// The invite's answer buttons: a solid circle with one glyph, 10% brighter
// on hover and scaled down while pressed (to 0.92, 0.88 on the mini ones).
Rectangle {
    id: button

    property real diameter: 44
    property color face
    property color ink: "#ffffff"
    property string glyph
    property real glyphSize: 20
    property string label

    signal clicked

    width: diameter
    height: diameter
    radius: diameter / 2
    color: mouse.containsMouse ? Qt.lighter(face, 1.1) : face
    scale: mouse.pressed ? (diameter < 30 ? 0.88 : 0.92) : 1

    Accessible.role: Accessible.Button
    Accessible.name: label

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    Glyph {
        anchors.centerIn: parent
        size: button.glyphSize
        color: button.ink
        text: button.glyph
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
