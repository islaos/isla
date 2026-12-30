// The Media card's transport: previous, play or pause, next.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.ui

Row {
    spacing: 4

    PillButton {
        anchors.verticalCenter: parent.verticalCenter
        bare: true
        opacity: Media.canGoPrevious ? 1 : 0.4
        label: qsTr("Previous")
        glyph: Theme.glyph.previous
        onClicked: Media.previous()
    }
    CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        glyphSize: 17
        label: Media.playing ? qsTr("Pause") : qsTr("Play")
        glyph: Media.playing ? Theme.glyph.pause : Theme.glyph.play
        onClicked: Media.togglePlaying()

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: Theme.fill
            z: -1
        }
    }
    PillButton {
        anchors.verticalCenter: parent.verticalCenter
        bare: true
        opacity: Media.canGoNext ? 1 : 0.4
        label: qsTr("Next")
        glyph: Theme.glyph.next
        onClicked: Media.next()
    }
}
