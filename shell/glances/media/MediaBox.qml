// The now playing box of the Media card: art 56, title and artist, previous, play and next, the seekable progress row.
import QtQuick
import qs.apps.spotify
import qs.glances.parts
import qs.glances.media.box
import qs.panel
import qs.services.state
import qs.services.system
import qs.ui

// Mock .i-media: 106 tall on the raised surface, r22, padding 10 14 12 12; the
// progress row is 38 px times either side of a 4 px bar.
Rectangle {
    id: box

    property real position: 0
    readonly property real shownPosition: bar.pressed ? bar.preview : position

    signal sought(real seconds)
    // The cover or the titles were clicked: go to where it plays.
    signal opened

    width: parent ? parent.width : 0
    implicitHeight: 106
    radius: 22
    color: Theme.raised

    Artwork {
        id: art

        x: 12
        y: 10
        size: 56
        radius: 12
        source: Media.art
    }

    Column {
        x: art.x + art.width + 12
        anchors.verticalCenter: art.verticalCenter
        width: transport.x - x - 12
        spacing: 2

        Label {
            width: parent.width
            size: 15
            bold: true
            elide: Text.ElideRight
            text: Media.title
        }
        Label {
            width: parent.width
            size: 13
            color: Theme.inkDim
            elide: Text.ElideRight
            text: Media.artist
        }
    }

    MouseArea {
        x: art.x
        y: art.y
        width: transport.x - x - 12
        height: art.height
        cursorShape: Qt.PointingHandCursor
        onClicked: box.opened()

        Accessible.role: Accessible.Button
        Accessible.name: qsTrId("glances.mediaBox.goTo").arg(Media.title)
        Accessible.onPressAction: box.opened()
    }

    BoxTransport {
        id: transport

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: art.verticalCenter
    }

    Time {
        id: elapsed

        x: 12
        anchors.verticalCenter: bar.verticalCenter
        text: Media.formatTime(box.shownPosition)
    }

    Time {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: bar.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: Media.length > 0 ? Media.formatTime(Media.length) : ""
    }

    MediaSeekBar {
        id: bar

        x: elapsed.x + elapsed.width + 4
        width: parent.width - x - 14 - 38 - 4
        y: parent.height - 12 - 18 + 2
        height: 18
        length: Media.length
        seekable: Media.canSeek
        clock: Spotify.clock
        follow: Media.fromSpotify
        fraction: Media.length > 0 ? Math.max(0, Math.min(1, box.shownPosition / Media.length)) : 0
        onSeek: seconds => {
            Media.seekTo(seconds);
            box.sought(seconds);
        }
    }

    component Time: Label {
        width: 38
        size: 11
        tnum: true
        color: Theme.inkDim
    }
}
