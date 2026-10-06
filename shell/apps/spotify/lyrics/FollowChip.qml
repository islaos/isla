// The chip that brings free-scrolled lyrics back to the current line (or F).
import QtQuick
import QtQuick.Effects
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

// 32 tall, tip fill, an accent arrow, the label and an F key cap. Slides
// up 10 px and fades in with `shown` (260 ms OutCubic); its bottom sits at
// `bottomY`.
Item {
    id: chip

    property bool shown: false
    property real bottomY: 0

    signal clicked

    width: row.implicitWidth + 22
    height: 32
    y: bottomY - height + (shown ? 0 : 10)
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    enabled: shown
    Accessible.role: Accessible.Button
    Accessible.name: "Back to the current line"

    Behavior on y {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : 260
            easing.type: Easing.OutCubic
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: 200
        }
    }

    RectangularShadow {
        anchors.fill: parent
        radius: 16
        blur: 24
        offset.y: 8
        color: Qt.rgba(0, 0, 0, 0.6)
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: mouse.containsMouse ? "#262935" : Theme.tip

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
    }

    Row {
        id: row

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            text: Icons.lyricsFollow
            color: Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Back to the current line"
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        KeyHint {
            anchors.verticalCenter: parent.verticalCenter
            keys: ["F"]
            small: true
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
