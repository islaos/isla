// Now playing card in the panel: art with the cover's glow, titles and like, transport and a seekable bar.
import QtQuick
import Quickshell.Widgets
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.panel.media
import qs.services.state
import qs.services.system
import qs.ui

// Now playing, inside the panel: art, title and artist, the transport,
// and a progress bar that seeks on release. When Spotify is the player
// (Media.fromSpotify) it also shows the like heart and a glow of the
// cover's color behind the art. The lyric line is the hub's Lyrics tile.
// Spotify polls while the card is on screen.
Item {
    id: card

    // Set by the parent while it is on screen; position only ticks then.
    property bool live: false
    property real mprisPosition: 0
    readonly property real position: Media.fromSpotify ? Media.spotifyPosition : mprisPosition
    // The home widget's Large form grows the art and rounds like a widget.
    property int artSize: 56
    property int cornerRadius: 22
    readonly property real inset: Math.max(12, (height - artSize - 26) / 2)
    // While dragging, the bar shows where the release will seek to.
    readonly property real shownPosition: bar.pressed ? bar.preview : position

    implicitHeight: 106

    function sync() {
        mprisPosition = Media.mprisPosition();
    }

    onLiveChanged: sync()

    Connections {
        target: Media

        function onPlayerChanged() {
            card.sync();
        }
    }

    ActiveHold {
        when: card.live && Spotify.ready
    }

    Timer {
        interval: 250
        repeat: true
        running: card.live && Media.playing && !Media.fromSpotify
        onTriggered: card.sync()
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: card.cornerRadius
        color: Theme.raised

        CoverGlow {
            x: -70
            y: -80
            tone: Media.coverTone
            on: Media.fromSpotify && Media.coverTone.hsvValue > 0
        }
    }

    Artwork {
        id: art

        x: 12
        y: card.inset
        size: card.artSize
        radius: 12
        source: Media.art
    }

    MediaTitles {
        x: art.x + art.width + 12
        anchors.verticalCenter: art.verticalCenter
        width: transport.x - x - 10
    }

    MediaTransport {
        id: transport

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: art.verticalCenter
    }

    TimeLabel {
        id: elapsed

        x: 12
        anchors.verticalCenter: bar.verticalCenter
        anchors.verticalCenterOffset: -1
        text: Media.formatTime(card.shownPosition)
    }

    TimeLabel {
        id: total

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: bar.verticalCenter
        anchors.verticalCenterOffset: -1
        horizontalAlignment: Text.AlignRight
        text: Media.length > 0 ? Media.formatTime(Media.length) : ""
    }

    MediaSeekBar {
        id: bar

        x: elapsed.x + elapsed.width + 4
        width: total.x - x - 4
        y: art.y + art.height + 8
        height: 18
        length: Media.length
        seekable: Media.canSeek
        clock: Spotify.clock
        follow: Media.fromSpotify
        fraction: Media.length > 0 ? Math.max(0, Math.min(1, card.shownPosition / Media.length)) : 0
        onSeek: seconds => {
            Media.seekTo(seconds);
            card.mprisPosition = seconds;
        }
    }
}
