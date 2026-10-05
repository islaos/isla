// Player transport: shuffle, previous, the solid play/pause disc, next, and repeat.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

Row {
    spacing: 10

    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 34
        quiet: !Spotify.shuffle
        on: Spotify.shuffle
        label: Spotify.shuffle ? "Shuffle on" : "Shuffle off"
        glyph: Icons.shuffle
        onClicked: Spotify.toggleShuffle()
    }
    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        quiet: true
        label: "Previous"
        glyph: Icons.previous
        onClicked: Spotify.previous()
    }

    // The one solid control: ink disc, black glyph.
    Item {
        id: playButton

        anchors.verticalCenter: parent.verticalCenter
        width: 46
        height: 46
        Accessible.role: Accessible.Button
        Accessible.name: Spotify.isPlaying ? "Pause" : "Play"

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.ink
            scale: playMouse.pressed ? 0.9 : (playMouse.containsMouse ? 1.05 : 1)

            Behavior on scale {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutBack
                }
            }

            Glyph {
                anchors.centerIn: parent
                // The play triangle's mass sits left of its box.
                anchors.horizontalCenterOffset: Spotify.isPlaying ? 0 : 1
                size: 22
                color: Theme.pill
                text: Spotify.isPlaying ? Icons.pause : Icons.play
            }
        }

        MouseArea {
            id: playMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Spotify.togglePlay()
        }
    }

    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        quiet: true
        label: "Next"
        glyph: Icons.next
        onClicked: Spotify.next()
    }
    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 34
        quiet: Spotify.repeat === "off"
        on: Spotify.repeat !== "off"
        label: Spotify.repeat === "track" ? "Repeat this song" : Spotify.repeat === "context" ? "Repeat on" : "Repeat off"
        glyph: Spotify.repeat === "track" ? Icons.repeatOnce : Icons.repeat
        onClicked: Spotify.cycleRepeat()
    }
}
