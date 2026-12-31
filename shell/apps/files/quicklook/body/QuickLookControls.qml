// The transport row of Quick Look's player: play/pause, elapsed time, a seek scrubber and the total.
import QtQuick
import qs.apps.files.widgets
import qs.apps.files
import qs.services.state
import qs.ui

Item {
    id: controls

    // The QuickLookMedia that owns the player (toggle, playing, clock, seekTo).
    required property var owner
    // Where the player is and how long it runs, in milliseconds.
    required property real position
    required property real duration

    CircleButton {
        id: playButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 32
        glyph: controls.owner.playing ? FileIcons.pause : FileIcons.play
        label: controls.owner.playing ? qsTrId("files.quickLookControls.pause") : qsTrId("files.quickLookControls.play")
        onClicked: controls.owner.toggle()
    }

    Text {
        id: elapsed

        anchors.left: playButton.right
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: controls.owner.clock(controls.position)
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
        text: controls.owner.clock(controls.duration)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Item {
        id: scrubber

        readonly property real ratio: controls.duration > 0 ? Math.min(1, controls.position / controls.duration) : 0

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
                if (controls.duration > 0)
                    controls.owner.seekTo(Math.max(0, Math.min(1, x / width)) * controls.duration);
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
