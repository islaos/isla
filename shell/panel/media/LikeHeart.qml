// The heart after the track title: accent when the song is in Liked Songs; toggles the like.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.services.system
import qs.ui

Item {
    id: heart

    width: 15
    height: 19

    Accessible.role: Accessible.Button
    Accessible.name: Media.liked ? "Remove from Liked Songs" : "Save to Liked Songs"

    Glyph {
        anchors.centerIn: parent
        size: 15
        text: Media.liked ? Icons.heart : Icons.heartOutline
        color: Media.liked ? Theme.accent : heartMouse.containsMouse ? Theme.ink : Theme.inkDim
        scale: heartMouse.pressed ? 0.92 : 1

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutBack
            }
        }
    }

    MouseArea {
        id: heartMouse

        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Media.toggleLike()
    }
}
