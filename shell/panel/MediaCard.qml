// Now playing card in the hover panel: art with the cover's glow, titles and like, transport, a seekable bar and the lyric line.
import QtQuick
import Quickshell.Widgets
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.lyrics
import qs.services.state
import qs.services.system
import qs.ui

// Now playing, inside the expanded island: art, title and artist, the
// transport, and a progress bar that seeks on release. When Spotify is the
// player (Media.fromSpotify) it also shows the like heart, a glow of the
// cover's color behind the art, and the current lyric line under the bar.
// Spotify polls while the card is on screen.
Item {
    id: card

    // Set by the parent while it is on screen; position only ticks then.
    property bool live: false
    property real mprisPosition: 0
    readonly property real position: Media.fromSpotify ? Media.spotifyPosition : mprisPosition
    // While dragging, the bar shows where the release will seek to.
    readonly property real shownPosition: bar.pressed ? bar.preview : position
    readonly property bool hasLyric: Media.lyricsAvailable && lyric.available

    implicitHeight: hasLyric ? 136 : 106

    function sync() {
        mprisPosition = Media.mprisPosition();
    }

    onLiveChanged: sync()

    Connections {
        target: Media

        function onPlayerChanged() {
            card.sync();
        }
    }

    ActiveHold {
        when: card.live && Spotify.ready
    }

    Timer {
        interval: 250
        repeat: true
        running: card.live && Media.playing && !Media.fromSpotify
        onTriggered: card.sync()
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised

        CoverGlow {
            x: -70
            y: -80
            tone: Media.coverTone
            on: Media.fromSpotify && Media.coverTone.hsvValue > 0
        }
    }

    Artwork {
        id: art

        x: 12
        y: 12
        size: 56
        radius: 12
        source: Media.art
    }

    Column {
        x: art.x + art.width + 12
        anchors.verticalCenter: art.verticalCenter
        width: transport.x - x - 10
        spacing: 2

        Row {
            width: parent.width
            height: 19
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - (like.visible ? like.width + parent.spacing : 0))
                elide: Text.ElideRight
                text: Media.title
                font.family: Theme.font
                font.pixelSize: Theme.fs(15)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }

            LikeHeart {
                id: like

                // The heart's ink sits low in its em box in the mock.
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 2
                visible: Media.canLike
            }
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: Media.artist
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: transport

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: art.verticalCenter
        spacing: 2

        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 34
            quiet: true
            opacity: Media.canGoPrevious ? 1 : 0.4
            label: "Previous track"
            glyph: Theme.glyph.previous
            onClicked: Media.previous()
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 40
            label: Media.playing ? "Pause" : "Play"
            glyph: Media.playing ? Theme.glyph.pause : Theme.glyph.play
            onClicked: Media.togglePlaying()
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 34
            quiet: true
            opacity: Media.canGoNext ? 1 : 0.4
            label: "Next track"
            glyph: Theme.glyph.next
            onClicked: Media.next()
        }
    }

    TimeLabel {
        id: elapsed

        x: 12
        anchors.verticalCenter: bar.verticalCenter
        anchors.verticalCenterOffset: -1
        text: Media.formatTime(card.shownPosition)
    }

    TimeLabel {
        id: total

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: bar.verticalCenter
        anchors.verticalCenterOffset: -1
        horizontalAlignment: Text.AlignRight
        text: Media.length > 0 ? Media.formatTime(Media.length) : ""
    }

    MediaSeekBar {
        id: bar

        x: elapsed.x + elapsed.width + 4
        width: total.x - x - 4
        y: art.y + art.height + 8
        height: 18
        length: Media.length
        seekable: Media.canSeek
        fraction: Media.length > 0 ? Math.max(0, Math.min(1, card.shownPosition / Media.length)) : 0
        onSeek: seconds => {
            Media.seekTo(seconds);
            card.mprisPosition = seconds;
        }
    }

    LyricLine {
        id: lyric

        x: 14
        // Centered in the 24 px row under the bar.
        y: bar.y + bar.height + 8 + Math.round((24 - implicitHeight) / 2)
        width: parent.width - 28
        height: implicitHeight
        visible: card.hasLyric
        live: card.live && Media.fromSpotify
        pixelSize: 14
        bold: true
    }

    component TimeLabel: Text {
        width: 38
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.features: { "tnum": 1 }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    // The heart after the title: accent when the song is in Liked Songs.
    component LikeHeart: Item {
        id: heart

        width: 15
        height: 19

        Accessible.role: Accessible.Button
        Accessible.name: Media.liked ? "Remove from Liked Songs" : "Save to Liked Songs"

        Glyph {
            anchors.centerIn: parent
            size: 15
            text: Media.liked ? Icons.heart : Icons.heartOutline
            color: Media.liked ? Theme.accent : heartMouse.containsMouse ? Theme.ink : Theme.inkDim
            scale: heartMouse.pressed ? 0.92 : 1

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutBack
                }
            }
        }

        MouseArea {
            id: heartMouse

            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Media.toggleLike()
        }
    }
}
