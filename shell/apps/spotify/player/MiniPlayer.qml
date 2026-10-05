// The player folded into a capsule at the foot of the browser.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// The player folded into an inset capsule at the foot of the browser, so
// what is playing stays in view while picking what plays next. Clicking
// the art or titles unfolds the full player again.
Item {
    id: mini

    readonly property var track: Spotify.track

    signal expand

    implicitHeight: 56

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.fill
    }

    CoverArt {
        id: art

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        source: mini.track ? mini.track.image : ""
        seed: mini.track ? mini.track.album : ""
        glyph: mini.track ? Icons.note : Icons.spotify
    }

    Column {
        id: titles

        x: art.x + art.width + 12
        width: buttons.x - x - 14
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -2
        spacing: 1

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: mini.track ? mini.track.title : "Nothing playing"
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
            color: mini.track ? Theme.ink : Theme.inkDim
            renderType: Text.NativeRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: Spotify.notice !== "" ? Spotify.notice : (mini.track ? mini.track.artists : (Spotify.device ? Spotify.device.name : "No active device"))
            font.family: Theme.font
            font.pixelSize: 12
            color: Spotify.notice !== "" && Spotify.noticeIsError ? Theme.danger : Theme.inkDim
            renderType: Text.NativeRendering
        }
    }

    // Position as a hairline under the titles.
    Rectangle {
        x: titles.x
        y: parent.height - 9
        width: titles.width
        height: 2
        radius: 1
        color: Qt.alpha(Theme.ink, 0.14)
        visible: mini.track !== null

        Rectangle {
            width: mini.track && mini.track.durationMs > 0 ? parent.width * Spotify.progressMs / mini.track.durationMs : 0
            height: parent.height
            radius: 1
            color: Theme.inkDim
        }
    }

    MouseArea {
        x: 0
        width: buttons.x
        height: parent.height
        cursorShape: Qt.PointingHandCursor
        onClicked: mini.expand()
        Accessible.role: Accessible.Button
        Accessible.name: "Show the player"
    }

    Row {
        id: buttons

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 34
            quiet: true
            label: "Previous"
            glyph: Icons.previous
            onClicked: Spotify.previous()
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 40
            quiet: true
            label: Spotify.isPlaying ? "Pause" : "Play"
            glyph: Spotify.isPlaying ? Icons.pause : Icons.play
            onClicked: Spotify.togglePlay()
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 34
            quiet: true
            label: "Next"
            glyph: Icons.next
            onClicked: Spotify.next()
        }
    }
}
