// Now playing card in the hover panel: art, titles, transport and a seekable progress bar.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

// Now playing, inside the expanded island: art, title and artist, the
// transport, and a progress bar that seeks on click or drag.
Item {
    id: card

    // Set by the parent while it is on screen; position only ticks then.
    property bool live: false
    readonly property var player: Media.player
    property real position: 0
    // While dragging, the bar shows where the release will seek to.
    readonly property real shownPosition: seek.pressed ? seek.preview : position

    implicitHeight: 106

    function sync() {
        if (player) {
            player.positionChanged();
            position = player.position;
        } else {
            position = 0;
        }
    }

    onPlayerChanged: sync()
    onLiveChanged: sync()

    Timer {
        interval: 250
        repeat: true
        running: card.live && Media.playing
        onTriggered: card.sync()
    }

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.fill
    }

    Artwork {
        id: art

        x: 12
        y: 12
        size: 56
        source: Media.art
    }

    Column {
        x: art.x + art.width + 12
        anchors.verticalCenter: art.verticalCenter
        width: transport.x - x - 10
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: Media.title
            font.family: Theme.font
            font.pixelSize: 15
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Text.NativeRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: Media.artist
            font.family: Theme.font
            font.pixelSize: 13
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }
    }

    Row {
        id: transport

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: art.verticalCenter
        spacing: 2

        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 34
            quiet: true
            opacity: card.player && card.player.canGoPrevious ? 1 : 0.4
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
            opacity: card.player && card.player.canGoNext ? 1 : 0.4
            label: "Next track"
            glyph: Theme.glyph.next
            onClicked: Media.next()
        }
    }

    Text {
        id: elapsed

        x: 14
        anchors.verticalCenter: bar.verticalCenter
        width: 38
        text: Media.formatTime(card.shownPosition)
        font.family: Theme.font
        font.pixelSize: 11
        font.features: { "tnum": 1 }
        color: Theme.inkDim
        renderType: Text.NativeRendering
    }

    Text {
        id: total

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: bar.verticalCenter
        width: 38
        horizontalAlignment: Text.AlignRight
        text: Media.length > 0 ? Media.formatTime(Media.length) : ""
        font.family: Theme.font
        font.pixelSize: 11
        font.features: { "tnum": 1 }
        color: Theme.inkDim
        renderType: Text.NativeRendering
    }

    Item {
        id: bar

        readonly property real fraction: Media.length > 0 ? Math.max(0, Math.min(1, card.shownPosition / Media.length)) : 0

        x: elapsed.x + elapsed.width + 4
        width: total.x - x - 4
        y: art.y + art.height + 10
        height: 18

        Rectangle {
            id: track

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: seek.containsMouse || seek.pressed ? 6 : 4
            radius: height / 2
            color: Theme.fillHover

            Behavior on height {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                width: Math.max(track.height, track.width * bar.fraction)
                height: parent.height
                radius: parent.radius
                color: Theme.ink
            }
        }

        MouseArea {
            id: seek

            property real preview: 0

            anchors.fill: parent
            enabled: Media.canSeek
            hoverEnabled: true
            cursorShape: Media.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
            preventStealing: true

            function at(x) {
                return Math.max(0, Math.min(1, x / width)) * Media.length;
            }

            onPressed: event => preview = at(event.x)
            onPositionChanged: event => {
                if (pressed)
                    preview = at(event.x);
            }
            onReleased: event => {
                Media.seekTo(at(event.x));
                card.position = at(event.x);
            }

            Accessible.role: Accessible.Slider
            Accessible.name: "Playback position"
        }
    }
}
