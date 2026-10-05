// Spotify's full player: art, titles, position and transport.
import QtQuick
import qs.apps.spotify
import qs.ui

// The island's player presentation: art and titles, the position, and the
// transport. Cover art is the only color on the black; everything else
// stays in the island's ink so the record itself carries the mood.
Item {
    id: card

    property bool shown: false

    readonly property int pad: 18
    readonly property int artSize: 64
    readonly property var track: Spotify.track
    readonly property bool isTrack: track !== null && track.uri.indexOf("spotify:track:") === 0
    readonly property real duration: track ? track.durationMs : 0

    signal browse(string section)

    implicitHeight: pad + artSize + 14 + 16 + 10 + 44 + 16

    TrackHeader {
        id: header

        shown: card.shown
        delay: 60
        x: card.pad
        y: card.pad
        width: card.width - 2 * card.pad
        height: card.artSize
        transformOrigin: Item.Left
        track: card.track
        isTrack: card.isTrack
        artSize: card.artSize
        onBrowse: section => card.browse(section)
    }

    PositionRow {
        shown: card.shown
        delay: 100
        x: card.pad
        y: card.pad + card.artSize + 14
        width: card.width - 2 * card.pad
        height: 16
        fromScale: 0.98
        track: card.track
        duration: card.duration
    }

    Reveal {
        shown: card.shown
        delay: 140
        x: 12
        y: card.pad + card.artSize + 14 + 16 + 10
        width: card.width - 24
        height: 44
        fromScale: 0.97

        PlayerShortcuts {
            anchors.left: parent.left
            anchors.leftMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            onBrowse: section => card.browse(section)
        }

        TransportControls {
            anchors.centerIn: parent
        }

        VolumeControl {
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
