// The Media bubble: round art 20 and the wave, or the wave alone while what plays is not shown.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

Item {
    id: mini

    // In the hub, which shows the art whatever the setting.
    property bool onPurpose: false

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
            visible: mini.onPurpose || IslaState.showPlaying
        }
        Waveform {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 12
            playing: Media.playing
        }
    }
}
