// The panel player's transport: previous, play or pause, next.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

Row {
    spacing: 2

    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 34
        quiet: true
        opacity: Media.canGoPrevious ? 1 : 0.4
        label: qsTrId("panel.mediaTransport.previousTrack")
        glyph: Theme.glyph.previous
        onClicked: Media.previous()
    }
    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        label: Media.playing ? qsTrId("panel.mediaTransport.pause") : qsTrId("panel.mediaTransport.play")
        glyph: Media.playing ? Theme.glyph.pause : Theme.glyph.play
        onClicked: Media.togglePlaying()
    }
    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 34
        quiet: true
        opacity: Media.canGoNext ? 1 : 0.4
        label: qsTrId("panel.mediaTransport.nextTrack")
        glyph: Theme.glyph.next
        onClicked: Media.next()
    }
}
