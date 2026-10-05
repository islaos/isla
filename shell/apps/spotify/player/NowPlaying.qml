// Spotify's full player: art, titles, position and transport.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// The island's player presentation: art and titles, the position, and the
// transport. Cover art is the only color on the black; everything else
// stays in the island's ink so the record itself carries the mood.
Item {
    id: card

    property bool shown: false

    readonly property int pad: 18
    readonly property int artSize: 64
    readonly property var track: Spotify.track
    readonly property bool isTrack: track !== null && track.uri.indexOf("spotify:track:") === 0
    readonly property real duration: track ? track.durationMs : 0

    signal browse(string section)

    implicitHeight: pad + artSize + 14 + 16 + 10 + 44 + 16

    Reveal {
        id: header

        shown: card.shown
        delay: 60
        x: card.pad
        y: card.pad
        width: card.width - 2 * card.pad
        height: card.artSize
        transformOrigin: Item.Left

        CoverArt {
            id: art

            width: card.artSize
            height: card.artSize
            source: card.track ? card.track.image : ""
            seed: card.track ? card.track.album : ""
            glyph: card.track ? Icons.note : Icons.spotify
        }

        Column {
            x: art.width + 14
            width: like.x - x - 10
            anchors.verticalCenter: art.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: card.track ? card.track.title : (Spotify.stateKnown ? "Nothing playing" : "Connecting to Spotify")
                font.family: Theme.font
                font.pixelSize: 17
                font.weight: Font.Bold
                color: card.track ? Theme.ink : Theme.inkDim
                renderType: Text.NativeRendering
            }

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: card.track ? card.track.artists : "Type to search, or press Tab for your library"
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
                        onClicked: card.browse("devices")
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
            visible: card.isTrack
            label: Spotify.liked ? "Remove from Liked Songs" : "Save to Liked Songs"
            glyph: Spotify.liked ? Icons.heart : Icons.heartOutline
            onClicked: Spotify.toggleLike()
        }
    }

    Reveal {
        shown: card.shown
        delay: 100
        x: card.pad
        y: card.pad + card.artSize + 14
        width: card.width - 2 * card.pad
        height: 16
        fromScale: 0.98

        Text {
            id: elapsed

            width: 40
            anchors.verticalCenter: parent.verticalCenter
            text: Spotify.formatTime(seek.dragging ? seek.dragValue * card.duration : Spotify.progressMs)
            font.family: Theme.font
            font.pixelSize: 12
            font.features: { "tnum": 1 }
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }

        Scrubber {
            id: seek

            x: elapsed.width + 4
            width: parent.width - 2 * x
            anchors.verticalCenter: parent.verticalCenter
            label: "Playback position"
            enabledInput: card.track !== null
            value: card.duration > 0 ? Spotify.progressMs / card.duration : 0
            onMoved: v => Spotify.seek(v * card.duration)
        }

        Text {
            width: 40
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: card.track ? "-" + Spotify.formatTime(card.duration - (seek.dragging ? seek.dragValue * card.duration : Spotify.progressMs)) : "0:00"
            font.family: Theme.font
            font.pixelSize: 12
            font.features: { "tnum": 1 }
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }
    }

    Reveal {
        shown: card.shown
        delay: 140
        x: 12
        y: card.pad + card.artSize + 14 + 16 + 10
        width: card.width - 24
        height: 44
        fromScale: 0.97

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            CircleButton {
                diameter: 34
                quiet: true
                label: "Search Spotify"
                glyph: Theme.glyph.search
                onClicked: card.browse("search")
            }
            CircleButton {
                diameter: 34
                quiet: true
                label: "Queue"
                glyph: Icons.queue
                onClicked: card.browse("queue")
            }
            CircleButton {
                diameter: 34
                quiet: !Spotify.playHere
                on: Spotify.playHere
                label: Spotify.playHere ? "Always play on " + Spotify.deviceName + " (on)" : "Always play on " + Spotify.deviceName + " (off)"
                glyph: Icons.computer
                onClicked: Spotify.setPlayHere(!Spotify.playHere)
            }
        }

        Row {
            anchors.centerIn: parent
            spacing: 10

            CircleButton {
                anchors.verticalCenter: parent.verticalCenter
                diameter: 34
                quiet: !Spotify.shuffle
                on: Spotify.shuffle
                label: Spotify.shuffle ? "Shuffle on" : "Shuffle off"
                glyph: Icons.shuffle
                onClicked: Spotify.toggleShuffle()
            }
            CircleButton {
                anchors.verticalCenter: parent.verticalCenter
                diameter: 40
                quiet: true
                label: "Previous"
                glyph: Icons.previous
                onClicked: Spotify.previous()
            }

            // The one solid control: ink disc, black glyph.
            Item {
                id: playButton

                anchors.verticalCenter: parent.verticalCenter
                width: 46
                height: 46
                Accessible.role: Accessible.Button
                Accessible.name: Spotify.isPlaying ? "Pause" : "Play"

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.ink
                    scale: playMouse.pressed ? 0.9 : (playMouse.containsMouse ? 1.05 : 1)

                    Behavior on scale {
                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.OutBack
                        }
                    }

                    Glyph {
                        anchors.centerIn: parent
                        // The play triangle's mass sits left of its box.
                        anchors.horizontalCenterOffset: Spotify.isPlaying ? 0 : 1
                        size: 22
                        color: Theme.pill
                        text: Spotify.isPlaying ? Icons.pause : Icons.play
                    }
                }

                MouseArea {
                    id: playMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Spotify.togglePlay()
                }
            }

            CircleButton {
                anchors.verticalCenter: parent.verticalCenter
                diameter: 40
                quiet: true
                label: "Next"
                glyph: Icons.next
                onClicked: Spotify.next()
            }
            CircleButton {
                anchors.verticalCenter: parent.verticalCenter
                diameter: 34
                quiet: Spotify.repeat === "off"
                on: Spotify.repeat !== "off"
                label: Spotify.repeat === "track" ? "Repeat this song" : Spotify.repeat === "context" ? "Repeat on" : "Repeat off"
                glyph: Spotify.repeat === "track" ? Icons.repeatOnce : Icons.repeat
                onClicked: Spotify.cycleRepeat()
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            opacity: Spotify.device && Spotify.device.supportsVolume ? 1 : 0.4

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                color: Theme.inkDim
                text: Spotify.volume <= 0 ? Theme.glyph.volumeOff : Spotify.volume < 34 ? Theme.glyph.volumeLow : Spotify.volume < 67 ? Theme.glyph.volumeMedium : Theme.glyph.volumeHigh
            }
            Scrubber {
                anchors.verticalCenter: parent.verticalCenter
                width: 78
                live: true
                label: "Spotify volume"
                enabledInput: Spotify.device !== null && Spotify.device.supportsVolume
                value: Spotify.volume / 100
                onMoved: v => Spotify.setVolume(v * 100)
            }
        }
    }
}
