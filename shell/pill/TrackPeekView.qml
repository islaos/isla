// Track change activity: the pill briefly shows the new cover, title and artist.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

// A new track: the pill grows just enough for the cover, the title and the
// artist, then settles back into the compact now-playing presentation.
Activity {
    id: peek

    required property string screenName

    name: "track"
    priority: 30
    wanted: Osd.kind === "track" && Osd.screen === screenName && Media.active
    radius: 26
    implicitWidth: 360
    implicitHeight: 56

    Reveal {
        anchors.fill: parent
        shown: peek.shown
        delay: 90
        fromScale: 0.94

        Artwork {
            id: art

            x: 10
            anchors.verticalCenter: parent.verticalCenter
            size: 38
            source: Media.art
        }

        Column {
            x: art.x + art.width + 12
            anchors.verticalCenter: parent.verticalCenter
            width: wave.x - x - 12
            spacing: 1

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: Media.title
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: Media.artist
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }
        }

        Waveform {
            id: wave

            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            playing: Media.playing && peek.shown
        }
    }
}
