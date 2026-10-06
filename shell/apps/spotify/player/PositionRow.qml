pragma ComponentBehavior: Bound

// Player position row: elapsed time, the seek scrubber with its drag preview, and the time left.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.view.hints
import qs.services.state

// 540 x 20: elapsed (40), the scrubber (452), the time left (40), 4 apart.
// While dragging, the labels show the release point in ink and
// `previewMs` carries it (the lyric strip shows that moment's line);
// nothing is sent until release.
Item {
    id: position

    property var track: null
    property bool showKeys: false
    readonly property real duration: track ? track.durationMs : 0
    readonly property real previewMs: seek.dragging ? seek.dragValue * duration : -1
    readonly property real atMs: previewMs >= 0 ? previewMs : Spotify.progressMs
    readonly property alias scrubber: seek

    implicitWidth: 540
    implicitHeight: 20

    component Time: Text {
        width: 40
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: seek.dragging ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }

    Time {
        text: position.track ? Spotify.formatTime(position.atMs) : "0:00"
    }

    Scrubber {
        id: seek

        x: 44
        width: 452
        anchors.verticalCenter: parent.verticalCenter
        label: "Playback position"
        enabledInput: position.track !== null
        value: position.duration > 0 ? Spotify.progressMs / position.duration : 0
        keyStep: position.duration > 0 ? 5000 / position.duration : 0.05
        tipText: f => Spotify.formatTime(f * position.duration)
        spokenValue: Spotify.formatTime(Spotify.progressMs) + " of " + Spotify.formatTime(position.duration)
        onMoved: v => Spotify.seek(v * position.duration)

        KeyTip {
            side: "above"
            text: "\u2190 \u2192"
            shown: position.showKeys
        }
    }

    Time {
        anchors.right: parent.right
        horizontalAlignment: Text.AlignRight
        text: position.track ? "-" + Spotify.formatTime(position.duration - position.atMs) : "0:00"
    }
}
