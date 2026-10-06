// The Mídia bubble: round art 20 and the wave.
import QtQuick
import qs.services.system
import qs.ui

Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        Artwork {
            anchors.verticalCenter: parent.verticalCenter
            size: 20
            radius: 10
            source: Media.art
        }
        Waveform {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 12
            playing: Media.playing
        }
    }
}
