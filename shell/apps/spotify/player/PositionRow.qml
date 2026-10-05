// Player position row: elapsed time, the seek scrubber, and the time left.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

Reveal {
    id: position

    property var track: null
    property real duration: 0

    Text {
        id: elapsed

        width: 40
        anchors.verticalCenter: parent.verticalCenter
        text: Spotify.formatTime(seek.dragging ? seek.dragValue * position.duration : Spotify.progressMs)
        font.family: Theme.font
        font.pixelSize: 12
        font.features: { "tnum": 1 }
        color: Theme.inkDim
        renderType: Text.NativeRendering
    }

    Scrubber {
        id: seek

        x: elapsed.width + 4
        width: parent.width - 2 * x
        anchors.verticalCenter: parent.verticalCenter
        label: "Playback position"
        enabledInput: position.track !== null
        value: position.duration > 0 ? Spotify.progressMs / position.duration : 0
        onMoved: v => Spotify.seek(v * position.duration)
    }

    Text {
        width: 40
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: position.track ? "-" + Spotify.formatTime(position.duration - (seek.dragging ? seek.dragValue * position.duration : Spotify.progressMs)) : "0:00"
        font.family: Theme.font
        font.pixelSize: 12
        font.features: { "tnum": 1 }
        color: Theme.inkDim
        renderType: Text.NativeRendering
    }
}
