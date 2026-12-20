// The media module of Home expanded: the album art, the title and the equalizer.
import QtQuick
import qs.services.system
import qs.ui

Row {
    spacing: 6

    Artwork {
        anchors.verticalCenter: parent.verticalCenter
        size: 20
        source: Media.art
    }
    ModuleLabel {
        text: Media.title
        bold: true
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
