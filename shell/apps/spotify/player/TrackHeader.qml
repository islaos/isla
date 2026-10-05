// Player header: cover art, title and artists, the device or notice line, and the like button.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

Reveal {
    id: header

    property var track: null
    property bool isTrack: false
    property int artSize: 64

    signal browse(string section)

    CoverArt {
        id: art

        width: header.artSize
        height: header.artSize
        source: header.track ? header.track.image : ""
        seed: header.track ? header.track.album : ""
        glyph: header.track ? Icons.note : Icons.spotify
    }

    Column {
        x: art.width + 14
        width: like.x - x - 10
        anchors.verticalCenter: art.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: header.track ? header.track.title : (Spotify.stateKnown ? "Nothing playing" : "Connecting to Spotify")
            font.family: Theme.font
            font.pixelSize: 17
            font.weight: Font.Bold
            color: header.track ? Theme.ink : Theme.inkDim
            renderType: Text.NativeRendering
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: header.track ? header.track.artists : "Type to search, or press Tab for your library"
            font.family: Theme.font
            font.pixelSize: 14
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }

        // Device, or a passing notice in its place. Click to pick a device.
        Row {
            width: parent.width
            spacing: 5
            topPadding: 2
            opacity: deviceMouse.containsMouse && Spotify.notice === "" ? 1 : 0.92
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 12
                visible: Spotify.notice === "" || !Spotify.noticeIsError
                color: Spotify.notice !== "" ? Theme.inkDim : Theme.inkFaint
                text: Spotify.notice !== "" ? Icons.queue : Icons.forDevice(Spotify.device ? Spotify.device.type : "Computer")
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 12
                visible: Spotify.notice !== "" && Spotify.noticeIsError
                color: Theme.danger
                text: Icons.alert
            }
            Text {
                id: deviceLine

                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 17
                elide: Text.ElideRight
                text: Spotify.notice !== "" ? Spotify.notice : (Spotify.device ? Spotify.device.name : "No active device") + "  \u203a"
                font.family: Theme.font
                font.pixelSize: 12
                font.underline: deviceMouse.containsMouse && Spotify.notice === ""
                color: Spotify.notice !== "" ? (Spotify.noticeIsError ? Theme.danger : Theme.inkDim) : Theme.inkFaint
                renderType: Text.NativeRendering

                MouseArea {
                    id: deviceMouse

                    anchors.fill: parent
                    anchors.margins: -3
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: header.browse("devices")
                }
            }
        }
    }

    CircleButton {
        id: like

        anchors.right: parent.right
        anchors.verticalCenter: art.verticalCenter
        diameter: 34
        quiet: true
        visible: header.isTrack
        label: Spotify.liked ? "Remove from Liked Songs" : "Save to Liked Songs"
        glyph: Spotify.liked ? Icons.heart : Icons.heartOutline
        onClicked: Spotify.toggleLike()
    }
}
