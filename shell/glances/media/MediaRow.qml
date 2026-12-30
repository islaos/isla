// The Media row in the pill: art 20, the title, the artist dim and the wave.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.glances.kit
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.services.system.media.sources
import qs.ui

// Mock .f-media: 32 tall, padding 0 14, 8 between parts (about 246 wide);
// title and artist elide at 150. With "Show what is playing" off only the
// wave is left. "+1" says something else plays too. On screen it holds Spotify's polling,
// so a Spotify song's state and lyrics (the Lyrics glance) come in.
GlanceRow {
    id: row

    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    ActiveHold {
        when: row.visible && Spotify.ready
    }

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        Artwork {
            anchors.verticalCenter: parent.verticalCenter
            size: 20
            radius: 6
            source: Media.art
            visible: IslaState.showPlaying
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 150)
            bold: true
            elide: Text.ElideRight
            text: Media.title
            visible: IslaState.showPlaying
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 150)
            color: Theme.inkDim
            elide: Text.ElideRight
            text: Media.artist
            visible: IslaState.showPlaying
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            color: Theme.inkDim
            text: "+" + (MediaSources.playing.length - 1)
            visible: MediaSources.several
        }
        Item {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: wave.implicitWidth + 2
            implicitHeight: wave.implicitHeight

            Waveform {
                id: wave

                x: 2
                playing: Media.playing
            }
        }
    }
}
