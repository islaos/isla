// The transport row of Quick Look's player: play/pause, elapsed time, a seek scrubber and the total.
import QtQuick
import qs.apps.files.widgets
import qs.apps.files
import qs.services.state
import qs.ui

Item {
    id: controls

    // The MediaPlayer and the QuickLookMedia that owns it (toggle, playing, clock).
    required property var engine
    required property var owner

    CircleButton {
        id: playButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 32
        glyph: controls.owner.playing ? FileIcons.pause : FileIcons.play
        label: controls.owner.playing ? "Pause" : "Play"
        onClicked: controls.owner.toggle()
    }

    Text {
        id: elapsed

        anchors.left: playButton.right
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: controls.owner.clock(controls.engine.position)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Text {
        id: total

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: controls.owner.clock(controls.engine.duration)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Item {
        id: scrubber

        readonly property real ratio: controls.engine.duration > 0 ? Math.min(1, controls.engine.position / controls.engine.duration) : 0

        anchors.left: elapsed.right
        anchors.right: total.left
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        height: 20

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 4
            radius: 2
            color: Theme.fillHover

            Rectangle {
                width: parent.width * scrubber.ratio
                height: parent.height
                radius: 2
                color: Theme.accent
            }
        }

        Rectangle {
            x: parent.width * scrubber.ratio - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: seek.pressed || seek.containsMouse ? 12 : 0
            height: width
            radius: width / 2
            color: Theme.ink

            Behavior on width {
                NumberAnimation {
                    duration: 120
                }
            }
        }

        MouseArea {
            id: seek

            function to(x) {
                if (controls.engine.seekable && controls.engine.duration > 0)
                    controls.engine.setPosition(Math.max(0, Math.min(1, x / width)) * controls.engine.duration);
            }

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => to(mouse.x)
            onPositionChanged: mouse => {
                if (pressed)
                    to(mouse.x);
            }
        }
    }
}
