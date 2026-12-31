// The Media card's foot: Spotify's shuffle, repeat and like, the player's name and the next song.
import QtQuick
import qs.apps.spotify
import qs.glances.parts
import qs.services.state
import qs.services.system
import qs.ui

Foot {
    property string upNext

    note: upNext !== "" ? qsTrId("glances.mediaFoot.upNext").arg(upNext) : ""

    FootIcon {
        on: Spotify.shuffle
        text: String.fromCodePoint(0xF049D)
        label: qsTrId("glances.mediaFoot.shuffle")
        visible: Media.fromSpotify
        onClicked: Spotify.toggleShuffle()
    }
    FootIcon {
        on: Spotify.repeat !== "off"
        text: String.fromCodePoint(Spotify.repeat === "track" ? 0xF0458 : 0xF0456)
        label: qsTrId("glances.mediaFoot.repeat")
        visible: Media.fromSpotify
        onClicked: Spotify.cycleRepeat()
    }
    PillButton {
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        bare: true
        on: Media.liked
        glyph: String.fromCodePoint(Media.liked ? 0xF02D1 : 0xF02D5)
        label: Media.liked ? qsTrId("glances.mediaFoot.liked") : qsTrId("glances.mediaFoot.like")
        visible: Media.canLike
        onClicked: Media.toggleLike()
    }
    Label {
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        color: Theme.inkDim
        text: Media.isMusic ? "" : Media.playerName
        visible: !Media.fromSpotify && text !== ""
    }

    // Mock .x-foot-icons: a bare 16 px glyph in ink dim (accent when on).
    component FootIcon: Glyph {
        id: icon

        property bool on: false
        property string label

        signal clicked

        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        size: 16
        color: on ? Theme.accent : iconMouse.containsMouse ? Theme.ink : Theme.inkDim

        Accessible.role: Accessible.Button
        Accessible.name: label

        MouseArea {
            id: iconMouse

            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: icon.clicked()
        }
    }
}
