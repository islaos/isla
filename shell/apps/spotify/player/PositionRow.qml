pragma ComponentBehavior: Bound

// Player position row: elapsed time, the seek scrubber with its drag preview, and the time left.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.view.hints
import qs.services.state
import qs.apps.spotify.player.scrub
import "../../../services/i18n/fill.js" as Fill

// 540 x 20: elapsed (40), the scrubber (452), the time left (40), 4 apart.
// While dragging, the labels show the release point in ink and
// `previewMs` carries it (the lyric strip shows that moment's line);
// nothing is sent until release. The scrubber follows Spotify's clock in
// C++; the labels change once a second.
Shifted {
    id: position

    property var track: null
    property bool showKeys: false
    property bool live: true
    property real restingOpacity: 1
    readonly property real duration: track ? track.durationMs : 0
    readonly property real previewMs: seek.dragging ? seek.dragValue * duration : -1
    readonly property alias scrubber: seek

    x: 20
    width: 540
    height: 20
    delay: 110
    fromScale: 0.98
    opacity: progress * restingOpacity
    enabled: shown && live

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
        text: position.track ? Spotify.formatTime(position.previewMs >= 0 ? position.previewMs : Spotify.elapsedSec * 1000) : "0:00"
    }

    Scrubber {
        id: seek

        x: 44
        width: 452
        anchors.verticalCenter: parent.verticalCenter
        label: qsTrId("spotify.positionRow.playbackPosition")
        enabledInput: position.track !== null
        clock: Spotify.clock
        // Whole seconds: the clock moves the bar itself.
        value: position.duration > 0 ? Spotify.elapsedSec * 1000 / position.duration : 0
        keyStep: position.duration > 0 ? 5000 / position.duration : 0.05
        tipText: f => Spotify.formatTime(f * position.duration)
        spokenValue: Fill.fill(qsTrId("spotify.positionRow.of"), [Spotify.formatTime(Spotify.elapsedSec * 1000), Spotify.formatTime(position.duration)])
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
        text: position.track ? "-" + Spotify.formatTime(position.previewMs >= 0 ? position.duration - position.previewMs : Spotify.remainingSec * 1000) : "0:00"
    }
}
