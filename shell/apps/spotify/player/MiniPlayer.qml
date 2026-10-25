// The player folded into a 60 px capsule at the foot of the browse and lyrics presentations.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.view.hints
import qs.services.state
import qs.ui

// 560 x 60, radius 20 (30 - 10), raised. The flying cover lands at its
// left (x 8) while browsing; in lyrics the cover sits in the header, so the
// titles start at 18. Titles, the notice in the sub line, and the position
// hairline unfold the player; the buttons are lyrics, previous, the solid
// play disc and next.
Item {
    id: mini

    property bool lyricsMode: false
    readonly property var track: Spotify.track
    readonly property int textX: lyricsMode ? 18 : 64
    readonly property bool noticing: Spotify.notice !== ""

    signal expand
    signal toggleLyrics

    implicitWidth: 560
    implicitHeight: 60

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.raised
    }

    Column {
        id: titles

        x: mini.textX
        width: buttons.x - x - 10
        anchors.verticalCenter: parent.verticalCenter

        Text {
            width: parent.width
            height: 18
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            text: mini.track ? mini.track.title : "Nothing playing"
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: mini.track ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
        }
        Row {
            width: parent.width
            height: 16
            spacing: 5

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: mini.noticing && text !== ""
                size: 12
                color: Spotify.noticeKind === "error" ? Theme.danger : Spotify.noticeKind === "ok" ? Theme.accent : Theme.inkDim
                text: Spotify.noticeGlyph !== "" ? Spotify.noticeGlyph : Spotify.noticeKind === "error" ? Icons.alert : ""
            }
            Text {
                width: parent.width - x
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: mini.noticing ? Spotify.notice : mini.track ? mini.track.artists : "Type to search"
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: mini.noticing && Spotify.noticeKind === "error" ? Theme.danger : Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    // Position as a hairline under the titles: its fill anchors to the
    // clock's edge (kit/Follow.qml), moved in C++, or without the module to
    // the polled position.
    Rectangle {
        id: hairline

        property Item edge: null

        Component.onCompleted: edge = Follow.edge(hairline, Spotify.clock, {})
        x: mini.textX
        y: parent.height - 11
        width: buttons.x - x - 10
        height: 2
        radius: 1
        color: Theme.line
        visible: mini.track !== null
        clip: true

        Item {
            id: polledEdge

            width: !hairline.edge && mini.track && mini.track.durationMs > 0 ? parent.width * Spotify.elapsedSec * 1000 / mini.track.durationMs : 0
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: hairline.edge ? hairline.edge.right : polledEdge.right
            height: parent.height
            color: Theme.inkDim
        }
    }

    MouseArea {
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
        anchors.rightMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        KeyButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: !Spotify.isEpisode
            diameter: 32
            dim: true
            toggled: mini.lyricsMode
            label: "Lyrics"
            glyph: Icons.microphone
            onClicked: mini.toggleLyrics()
        }
        KeyButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 34
            glyphSize: 17
            dim: true
            label: "Previous"
            glyph: Icons.previous
            onClicked: Spotify.previous()
        }
        KeyButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 38
            glyphSize: 18
            solid: true
            glyphOffset: Spotify.isPlaying ? 0 : 2
            label: Spotify.isPlaying ? "Pause" : "Play"
            glyph: Spotify.isPlaying ? Icons.pause : Icons.play
            onClicked: Spotify.togglePlay()
        }
        KeyButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 34
            glyphSize: 17
            dim: true
            label: "Next"
            glyph: Icons.next
            onClicked: Spotify.next()
        }
    }
}
