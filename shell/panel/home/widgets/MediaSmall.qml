// The media widget's S form: the cover, a click plays or pauses.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

Item {
    Artwork {
        id: art

        anchors.centerIn: parent
        size: 46
        radius: 12
        source: Media.art
    }

    Rectangle {
        anchors.centerIn: parent
        width: 28
        height: 28
        radius: 14
        color: Theme.sheet
        opacity: 0.85

        Glyph {
            anchors.centerIn: parent
            size: 16
            text: Media.playing ? Theme.glyph.pause : Theme.glyph.play
        }
    }

    MouseArea {
        anchors.fill: art
        cursorShape: Qt.PointingHandCursor
        onClicked: Media.togglePlaying()
        Accessible.role: Accessible.Button
        Accessible.name: (Media.playing ? qsTrId("panel.mediaSmall.pause") : qsTrId("panel.mediaSmall.play")) + " " + Media.title
    }
}
