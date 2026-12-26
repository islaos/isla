// The media module of Home expanded: the album art, the title and the equalizer, or the equalizer alone.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

Row {
    spacing: 6

    Artwork {
        anchors.verticalCenter: parent.verticalCenter
        size: 20
        source: Media.art
        visible: IslaState.showPlaying
    }
    ModuleLabel {
        text: Media.title
        bold: true
        limit: 110
        visible: IslaState.showPlaying
    }
    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: wave.implicitWidth + 2
        height: wave.implicitHeight

        Waveform {
            id: wave

            anchors.right: parent.right
            playing: Media.playing
        }
    }
}
