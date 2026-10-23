// Setup card action button: a pill with a label and an Enter or key hint, filled for the main action.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui
import qs.ui.motion

Item {
    id: pill

    property string text
    property string hint: filled ? "\u23ce" : ""
    property bool filled: false

    signal clicked

    width: content.implicitWidth + 32
    height: 34
    Accessible.role: Accessible.Button
    Accessible.name: text

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: pillMouse.containsMouse ? Theme.fillHover : Theme.fill
        scale: pillMouse.pressed ? 0.96 : 1

        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        // The accent face fades in by opacity over the fill.
        HoverFill {
            anchors.fill: parent
            radius: parent.radius
            color: pillMouse.containsMouse ? Theme.mix(Theme.accent, Theme.inkOnAccent, 0.12) : Theme.accent
            on: pill.filled

            Behavior on color {
                ColorAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Row {
        id: content

        anchors.centerIn: parent
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: pill.filled ? Theme.inkOnAccent : Theme.ink
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: pill.filled
            size: 13
            color: Qt.alpha(Theme.inkOnAccent, 0.7)
            text: Icons.enter
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !pill.filled && pill.hint !== ""
            text: pill.hint
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: pillMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
    }
}
